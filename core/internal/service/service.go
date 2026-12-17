// Package service coordinates store, engine, platform VPN, imports and pings.
package service

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"strings"
	"sync"
	"time"

	"onebox/core/internal/engine"
	"onebox/core/internal/logx"
	"onebox/core/internal/model"
	"onebox/core/internal/parse"
	"onebox/core/internal/store"
	"onebox/core/internal/vpn"
	"onebox/core/internal/xraycfg"
)

// Traffic holds session counters.
type Traffic struct {
	Rx uint64 `json:"rx"`
	Tx uint64 `json:"tx"`
}

// SharedImportResult is the result of importing a share payload.
type SharedImportResult struct {
	Recognized         bool `json:"recognized"`
	SubscriptionsAdded int  `json:"subscriptionsAdded"`
	ServersAdded       int  `json:"serversAdded"`
	Failed             int  `json:"failed"`
}

// State is the complete state exposed to UI.
type State struct {
	Settings               model.Settings             `json:"settings"`
	Subscriptions          []model.Subscription       `json:"subscriptions"`
	SelectedSubscriptionID *string                    `json:"selectedSubscriptionId"`
	UserConfig             string                     `json:"userConfig"`
	Status                 model.VpnStatus            `json:"status"`
	Pings                  map[string]model.PingState `json:"pings"`
	Traffic                Traffic                    `json:"traffic"`
	KillSwitchActive       bool                       `json:"killSwitchActive"`
	CoreVersion            string                     `json:"coreVersion"`
}

// Service is the application logic controller.
type Service struct {
	Store  *store.Store
	Engine *engine.Engine
	VPN    vpn.Platform
	Log    *logx.Logger

	emitMu sync.RWMutex
	emit   func(event string, data any)

	opMu       sync.Mutex
	httpClient *http.Client
	connected  bool
	ksActive   bool
}

// New creates the service rooted at dataDir.
func New(dataDir string, log *logx.Logger, tunSocket string) (*Service, error) {
	st, err := store.Open(dataDir)
	if err != nil {
		return nil, err
	}
	eng := engine.New(dataDir, log)
	s := &Service{
		Store:  st,
		Engine: eng,
		VPN:    vpn.New(log, tunSocket),
		Log:    log,
		httpClient: &http.Client{
			Timeout: 45 * time.Second,
		},
	}
	eng.SetCallbacks(func(st model.VpnStatus) {
		s.Emit("status", st)
	}, func(id string, ps model.PingState) {
		s.Emit("ping", map[string]any{"serverId": id, "state": ps})
	})
	// Apply log retention from settings.
	log.SetRetention(model.RetentionDays(st.Settings().LogRetention))
	return s, nil
}

// SetEmitter sets the event callback (used by the RPC server).
func (s *Service) SetEmitter(fn func(event string, data any)) {
	s.emitMu.Lock()
	s.emit = fn
	s.emitMu.Unlock()
}

// Emit sends an event through the callback.
func (s *Service) Emit(event string, data any) {
	s.emitMu.RLock()
	fn := s.emit
	s.emitMu.RUnlock()
	if fn != nil {
		fn(event, data)
	}
}

// UserAgent returns the configured subscription User-Agent.
func (s *Service) UserAgent() string {
	ua := strings.TrimSpace(s.Store.Settings().SubscriptionUserAgent)
	if ua == "" {
		ua = "OneBox/1.0"
	}
	return ua
}

// State returns the complete UI state.
func (s *Service) State() State {
	st := s.Store.Settings()
	rx, tx := s.Engine.Traffic()
	var pings map[string]model.PingState
	if s.Engine != nil {
		pings = s.Engine.Pings()
	}
	s.opMu.Lock()
	ks := s.ksActive
	s.opMu.Unlock()
	return State{
		Settings:               st,
		Subscriptions:          s.Store.Subscriptions(),
		SelectedSubscriptionID: s.Store.SelectedSubscriptionID(),
		UserConfig:             s.Store.UserConfig(),
		Status:                 s.Engine.Status(),
		Pings:                  pings,
		Traffic:                Traffic{Rx: rx, Tx: tx},
		KillSwitchActive:       ks,
		CoreVersion:            s.Engine.Version(),
	}
}

// UpdateSettings persists settings and applies side effects.
func (s *Service) UpdateSettings(st model.Settings) model.Settings {
	st.UserConfig = ""
	saved := s.Store.UpdateSettings(st)
	s.Log.SetRetention(model.RetentionDays(saved.LogRetention))
	if s.ksActive && !saved.KillSwitch {
		// Turning Kill Switch off while disconnected releases rules/fd.
		s.opMu.Lock()
		connected := s.connected
		s.opMu.Unlock()
		if !connected {
			_ = s.SetKillSwitch(false)
		}
	} else if !s.ksActive && saved.KillSwitch {
		s.opMu.Lock()
		connected := s.connected
		s.opMu.Unlock()
		if !connected {
			_ = s.SetKillSwitch(true)
		}
	}
	s.Emit("settings", saved)
	return saved
}

// ResetSettings resets settings to defaults.
func (s *Service) ResetSettings() model.Settings {
	saved := s.Store.ResetSettings()
	s.Log.SetRetention(model.RetentionDays(saved.LogRetention))
	_ = s.SetKillSwitch(false)
	s.Emit("settings", saved)
	return saved
}

// ResetAll clears subscriptions, selection, settings and user config.
func (s *Service) ResetAll() model.Settings {
	_ = s.Disconnect()
	_ = s.SetKillSwitch(false)
	s.Store.ClearAll()
	s.Store.SaveUserConfig("")
	saved := s.Store.ResetSettings()
	s.Log.SetRetention(model.RetentionDays(saved.LogRetention))
	s.Log.I("app: full reset performed")
	s.Emit("settings", saved)
	s.Emit("subscriptions", s.subscriptionsEvent())
	s.Emit("userConfig", "")
	return saved
}

func (s *Service) subscriptionsEvent() map[string]any {
	return map[string]any{
		"subscriptions":          s.Store.Subscriptions(),
		"selectedSubscriptionId": s.Store.SelectedSubscriptionID(),
	}
}

func (s *Service) emitSubscriptions() {
	s.Emit("subscriptions", s.subscriptionsEvent())
}

// SaveUserConfig stores the user's JSON config.
func (s *Service) SaveUserConfig(raw string) {
	s.Store.SaveUserConfig(raw)
	s.Log.I("user config saved (%d bytes)", len(raw))
	s.Emit("userConfig", strings.TrimSpace(raw))
}

// ── Import / subscriptions ───────────────────────────────────────────────

func failure(reason string) model.ImportResult {
	return model.ImportResult{OK: false, Reason: reason}
}

// AddText imports arbitrary text: URL subscription, share links, JSON/base64.
func (s *Service) AddText(raw string) model.ImportResult {
	text := strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(raw), "\uFEFF"))
	if text == "" {
		return failure(model.ReasonEmptyContent)
	}
	return s.route(text, 0)
}

func (s *Service) route(text string, depth int) model.ImportResult {
	if url, reason := parse.ValidateSubscriptionURL(text); url != "" {
		s.Log.I("import: recognized subscription URL")
		return s.importURL(url)
	} else if reason == model.ReasonInsecureURL {
		s.Log.W("import: rejected insecure http:// subscription URL")
		return failure(model.ReasonInsecureURL)
	}

	if content := parse.DetectImport(text); content != nil {
		if len(content.Servers) > 0 {
			return s.mergeIntoStandard(content.Servers)
		}
		if len(content.Configs) > 0 {
			var servers []model.Server
			for _, cfg := range content.Configs {
				if srv := parse.ParseXrayConfig(cfg.JSON, cfg.Name); srv != nil {
					servers = append(servers, *srv)
				}
			}
			if len(servers) == 0 {
				return failure(model.ReasonUnrecognized)
			}
			return s.mergeIntoStandard(servers)
		}
	}

	if depth < 3 {
		if decoded := parse.DecodeBase64OrNull(text); decoded != nil {
			if url, _ := parse.ValidateSubscriptionURL(*decoded); url != "" {
				s.Log.I("import: base64-wrapped subscription URL")
				return s.importURL(url)
			}
		}
	}
	return failure(model.ReasonUnrecognized)
}

func (s *Service) mergeIntoStandard(servers []model.Server) model.ImportResult {
	distinct := model.DistinctServers(servers)
	if len(distinct) == 0 {
		return failure(model.ReasonUnrecognized)
	}
	sub, added := s.Store.MergeServersIntoStandardProfile(distinct, "Servers")
	if sub == nil || added <= 0 {
		return failure(model.ReasonNoNewServers)
	}
	s.Log.I("import: added %d servers to standard profile (total %d)", added, len(sub.Servers))
	s.emitSubscriptions()
	return model.ImportResult{
		OK: true, Subscription: sub, Created: false,
		ServersCount: len(sub.Servers), ServersAdded: added,
	}
}

type fetchResponse struct {
	headers map[string]string
	body    string
}

func (s *Service) fetchSubscription(rawURL string) (*fetchResponse, error) {
	req, err := http.NewRequest(http.MethodGet, rawURL, nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("User-Agent", s.UserAgent())
	resp, err := s.httpClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return nil, fmt.Errorf("HTTP %d", resp.StatusCode)
	}
	body, err := io.ReadAll(io.LimitReader(resp.Body, 32*1024*1024))
	if err != nil {
		return nil, err
	}
	if strings.TrimSpace(string(body)) == "" {
		return nil, errors.New("empty response body")
	}
	headers := map[string]string{}
	for k, v := range resp.Header {
		headers[strings.ToLower(k)] = strings.Join(v, ", ")
	}
	return &fetchResponse{headers: headers, body: string(body)}, nil
}

func (s *Service) importURL(url string) model.ImportResult {
	resp, err := s.fetchSubscription(url)
	if err != nil {
		s.Log.E("import: failed to fetch subscription: %v", err)
		return failure(model.ReasonNetwork)
	}
	meta := parse.ParseSubscriptionHeaders(resp.headers)
	content := parse.DetectImport(resp.body)
	if content == nil {
		return failure(model.ReasonEmptyContent)
	}
	title := url
	if meta.Title != nil && strings.TrimSpace(*meta.Title) != "" {
		title = strings.TrimSpace(*meta.Title)
	} else if host := parse.SubscriptionHost(url); host != "" {
		title = host
	}
	desc := ""
	if meta.Announce != nil {
		desc = *meta.Announce
	}
	existing := s.Store.FindByURL(url)

	var servers []model.Server
	switch {
	case len(content.Servers) > 0:
		servers = content.Servers
	case len(content.Configs) > 0:
		for _, cfg := range content.Configs {
			if srv := parse.ParseXrayConfig(cfg.JSON, cfg.Name); srv != nil {
				servers = append(servers, *srv)
			}
		}
	}
	if len(servers) == 0 {
		return failure(model.ReasonEmptyContent)
	}
	sub := model.Subscription{
		ID:               model.NewID(),
		Title:            title,
		Description:      desc,
		UsedBytes:        meta.UsedBytes(),
		TrafficLimit:     meta.TotalBytes,
		ExpireAtMillis:   meta.ExpireAtMillis,
		Servers:          servers,
		URL:              url,
		LastUpdateMillis: time.Now().UnixMilli(),
	}
	created := existing == nil
	if existing != nil {
		sub.ID = existing.ID
		sub.SelectedServerID = existing.SelectedServerID
		if existing.Title != "" {
			// Keep latest metadata title (provider may update it).
			sub.Title = title
		}
	}
	saved := s.Store.UpsertSubscription(sub)
	s.Log.I("import: subscription %q %s, %d servers", saved.Title, map[bool]string{true: "created", false: "updated"}[created], len(saved.Servers))
	s.emitSubscriptions()
	return model.ImportResult{
		OK: true, Subscription: &saved, Created: created,
		ServersCount: len(saved.Servers), ServersAdded: len(saved.Servers),
	}
}

// RefreshSubscription refetches a URL subscription by id.
func (s *Service) RefreshSubscription(id string) model.ImportResult {
	sub := s.Store.FindByID(id)
	if sub == nil {
		return failure(model.ReasonInvalidURL)
	}
	if strings.TrimSpace(sub.URL) == "" {
		return failure(model.ReasonEmptyContent)
	}
	return s.importURL(sub.URL)
}

// ImportShared imports a QR share payload.
func (s *Service) ImportShared(payload string) SharedImportResult {
	entries := ShareDecode(payload)
	if entries == nil {
		return SharedImportResult{Recognized: false}
	}
	res := SharedImportResult{Recognized: true}
	for _, e := range entries {
		if e.URL != "" {
			r := s.AddText(e.URL)
			if r.OK {
				res.SubscriptionsAdded++
				res.ServersAdded += r.ServersCount
			} else {
				res.Failed++
				s.Log.W("share import: %s failed: %s", e.URL, r.Reason)
			}
			continue
		}
		if len(e.Servers) == 0 {
			res.Failed++
			continue
		}
		r := s.mergeIntoStandard(e.Servers)
		if r.OK {
			res.SubscriptionsAdded++
			res.ServersAdded += r.ServersAdded
		}
	}
	s.Log.I("share import: subs=%d servers=%d failed=%d", res.SubscriptionsAdded, res.ServersAdded, res.Failed)
	return res
}

// ShareEncode encodes all subscriptions into a QR payload.
func (s *Service) ShareEncode() string {
	return ShareEncode(s.Store.Subscriptions())
}

// ExportJSON exports all servers and subscription configs as one JSON array.
func (s *Service) ExportJSON() string {
	items := []any{}
	for _, sub := range s.Store.Subscriptions() {
		for _, srv := range sub.Servers {
			items = append(items, ServerExportObject(srv))
		}
		if strings.TrimSpace(sub.JSON) != "" {
			var cfg any
			if json.Unmarshal([]byte(sub.JSON), &cfg) == nil {
				items = append(items, cfg)
			}
		}
	}
	b, _ := json.MarshalIndent(items, "", "  ")
	return string(b)
}

// SelectSubscription chooses a subscription ("" clears selection -> JSON config).
func (s *Service) SelectSubscription(id string) bool {
	var ok bool
	if id == "" {
		s.Store.ClearSelection()
		ok = true
	} else {
		ok = s.Store.SelectSubscription(id)
	}
	if ok {
		s.emitSubscriptions()
	}
	return ok
}

// RemoveSubscription deletes a subscription.
func (s *Service) RemoveSubscription(id string) bool {
	ok := s.Store.RemoveSubscription(id)
	if ok {
		s.emitSubscriptions()
	}
	return ok
}

// SelectServer selects a server and makes its subscription active.
func (s *Service) SelectServer(subID, serverID string) bool {
	ok := s.Store.SelectServer(subID, serverID)
	if ok {
		s.emitSubscriptions()
	}
	return ok
}

// RemoveServer removes a server from a subscription.
func (s *Service) RemoveServer(subID, serverID string) bool {
	ok := s.Store.RemoveServer(subID, serverID)
	if ok {
		s.emitSubscriptions()
	}
	return ok
}

// ServerEditableJSON returns editable JSON for one server.
func (s *Service) ServerEditableJSON(subID, serverID string) (string, error) {
	sub := s.Store.FindByID(subID)
	if sub == nil {
		return "", store.ErrNotFound
	}
	for _, srv := range sub.Servers {
		if srv.ID == serverID {
			return ServerEditableJSON(srv), nil
		}
	}
	return "", store.ErrNotFound
}

// UpdateServerJSON applies edited JSON and returns the resulting server.
func (s *Service) UpdateServerJSON(subID, serverID, text string) (*model.Server, error) {
	sub := s.Store.FindByID(subID)
	if sub == nil {
		return nil, store.ErrNotFound
	}
	var orig *model.Server
	for i := range sub.Servers {
		if sub.Servers[i].ID == serverID {
			orig = &sub.Servers[i]
			break
		}
	}
	if orig == nil {
		return nil, store.ErrNotFound
	}
	edited := ParseEditedServerJSON(text, *orig)
	if edited == nil {
		return nil, errors.New("invalid server JSON")
	}
	if !s.Store.UpdateServer(subID, *edited) {
		return nil, store.ErrNotFound
	}
	s.Log.I("server %s updated in subscription %s", serverID, subID)
	s.emitSubscriptions()
	return edited, nil
}

// PingServer starts pinging a server in the background. The server may live
// in any subscription when subID is empty or the id is not found there.
func (s *Service) PingServer(subID, serverID string) bool {
	var candidates []model.Subscription
	if subID != "" {
		if sub := s.Store.FindByID(subID); sub != nil {
			candidates = append(candidates, *sub)
		}
	} else if sub := s.Store.SelectedSubscription(); sub != nil {
		candidates = append(candidates, *sub)
	}
	for _, sub := range s.Store.Subscriptions() {
		if subID != "" && sub.ID == subID {
			continue
		}
		if len(candidates) > 0 && sub.ID == candidates[0].ID {
			continue
		}
		candidates = append(candidates, sub)
	}
	st := s.Store.Settings()
	for _, sub := range candidates {
		for _, srv := range sub.Servers {
			if srv.ID == serverID {
				s.Engine.PingAsync(srv, st)
				return true
			}
		}
	}
	return false
}

// PingAll starts pinging every server in a subscription. An empty subID pings
// every server across all subscriptions.
func (s *Service) PingAll(subID string) int {
	st := s.Store.Settings()
	if subID == "" {
		count := 0
		for _, sub := range s.Store.Subscriptions() {
			for _, srv := range sub.Servers {
				s.Engine.PingAsync(srv, st)
				count++
			}
		}
		return count
	}
	sub := s.Store.FindByID(subID)
	if sub == nil {
		return 0
	}
	for _, srv := range sub.Servers {
		s.Engine.PingAsync(srv, st)
	}
	return len(sub.Servers)
}

// ── VPN ──────────────────────────────────────────────────────────────────

func (s *Service) activeConfig() (cfg string, serverAddr string, err error) {
	settings := s.Store.Settings()
	if sub := s.Store.SelectedSubscription(); sub != nil {
		if srv := sub.SelectedServer(); srv != nil {
			addr := ""
			if !srv.Protocol.IsDirect() {
				addr = srv.Address
			}
			return xraycfg.Build(*srv, settings.BlockAds, settings.Network), addr, nil
		}
	}
	if u := strings.TrimSpace(s.Store.UserConfig()); u != "" {
		var obj map[string]any
		if json.Unmarshal([]byte(u), &obj) == nil {
			for _, item := range toSlice(obj["outbounds"]) {
				ob, _ := item.(map[string]any)
				if ob == nil {
					continue
				}
				if srv := extractOutboundAddress(ob); srv != "" {
					return u, srv, nil
				}
			}
		}
		return u, "", nil
	}
	return xraycfg.DefaultConfig, "", nil
}

func toSlice(v any) []any {
	a, _ := v.([]any)
	return a
}

func extractOutboundAddress(ob map[string]any) string {
	settings, _ := ob["settings"].(map[string]any)
	if settings == nil {
		return ""
	}
	if vnext, ok := settings["vnext"].([]any); ok && len(vnext) > 0 {
		if d, ok := vnext[0].(map[string]any); ok {
			if a, ok := d["address"].(string); ok {
				return a
			}
		}
	}
	if servers, ok := settings["servers"].([]any); ok && len(servers) > 0 {
		if s, ok := servers[0].(map[string]any); ok {
			if a, ok := s["address"].(string); ok {
				return a
			}
		}
	}
	if a, ok := settings["address"].(string); ok {
		return a
	}
	return ""
}

// Connect starts the VPN/proxy.
func (s *Service) Connect() error {
	s.opMu.Lock()
	defer s.opMu.Unlock()
	if s.connected || s.Engine.IsRunning() {
		return nil
	}
	settings := s.Store.Settings()
	s.Log.I("vpn: connect requested (mode=%s)", settings.ConnectionMode)

	if s.ksActive {
		_ = s.VPN.DisableKillSwitch(context.Background())
		s.ksActive = false
	}

	cfg, serverAddr, err := s.activeConfig()
	if err != nil {
		return err
	}
	if settings.ConnectionMode == model.ModeProxy {
		full := xraycfg.WithSocks(cfg)
		if err := s.Engine.Start(full, -1); err != nil {
			s.Log.E("vpn: proxy start failed: %v", err)
			return err
		}
		s.connected = true
		s.Emit("status", s.Engine.Status())
		return nil
	}

	opts := vpn.Options{
		MTU:            settings.Network.MTU,
		ServerAddress:  serverAddr,
		ExcludedRoutes: xraycfg.NormalizeExcludedRoutes(settings.Network.ExcludedRoutes),
		Mode:           settings.ConnectionMode,
		TunName:        "onebox0",
	}
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	fd, err := s.VPN.OpenTun(ctx, opts)
	if err != nil {
		s.Log.E("vpn: tun open failed: %v", err)
		s.Engine.MarkError(err.Error())
		return err
	}
	withSocks := settings.ConnectionMode == model.ModeTUNPlusProxy
	full := xraycfg.WithTun(cfg, opts.TunName, opts.MTU, withSocks)
	if err := s.Engine.Start(full, fd); err != nil {
		s.Log.E("vpn: engine start failed: %v", err)
		s.VPN.Close(false)
		return err
	}
	if err := s.VPN.AfterStart(ctx, opts); err != nil {
		s.Log.E("vpn: post-start config failed: %v", err)
		s.Engine.Stop(3 * time.Second)
		s.VPN.Close(false)
		return err
	}
	s.connected = true
	s.Log.I("vpn: connected")
	s.Emit("status", s.Engine.Status())
	return nil
}

// Disconnect stops the VPN/proxy and applies Kill Switch if enabled.
func (s *Service) Disconnect() error {
	s.opMu.Lock()
	defer s.opMu.Unlock()
	settings := s.Store.Settings()
	s.Log.I("vpn: disconnect requested")
	s.Engine.Stop(3 * time.Second)
	keep := settings.KillSwitch
	s.VPN.Close(keep)
	s.connected = false
	if keep {
		opts := vpn.Options{
			MTU:            settings.Network.MTU,
			ServerAddress:  currentServerAddress(s.Store),
			ExcludedRoutes: xraycfg.NormalizeExcludedRoutes(settings.Network.ExcludedRoutes),
			Mode:           settings.ConnectionMode,
			TunName:        "onebox0",
		}
		if err := s.VPN.EnableKillSwitch(context.Background(), opts); err != nil {
			s.Log.W("vpn: Kill Switch enable failed: %v", err)
			s.ksActive = false
		} else {
			s.ksActive = true
		}
	} else {
		_ = s.VPN.DisableKillSwitch(context.Background())
		s.ksActive = false
	}
	s.Engine.MarkStopped()
	s.Emit("status", s.Engine.Status())
	return nil
}

func currentServerAddress(st *store.Store) string {
	if sub := st.SelectedSubscription(); sub != nil {
		if srv := sub.SelectedServer(); srv != nil && !srv.Protocol.IsDirect() {
			return srv.Address
		}
	}
	return ""
}

// SetKillSwitch enables or disables Kill Switch (also persists the setting).
func (s *Service) SetKillSwitch(enabled bool) error {
	s.opMu.Lock()
	defer s.opMu.Unlock()
	settings := s.Store.Settings()
	settings.KillSwitch = enabled
	settings = s.Store.UpdateSettings(settings)
	s.Emit("settings", settings)
	ctx := context.Background()
	opts := vpn.Options{
		MTU:            settings.Network.MTU,
		ServerAddress:  currentServerAddress(s.Store),
		ExcludedRoutes: xraycfg.NormalizeExcludedRoutes(settings.Network.ExcludedRoutes),
		Mode:           settings.ConnectionMode,
		TunName:        "onebox0",
	}
	if !enabled {
		_ = s.VPN.DisableKillSwitch(ctx)
		if !s.connected {
			s.VPN.Close(false)
		}
		s.ksActive = false
		s.Log.I("vpn: Kill Switch disabled")
		s.Emit("status", s.Engine.Status())
		return nil
	}
	if s.connected {
		// When connected the tunnel itself is allowed; rules protect against leaks.
		if err := s.VPN.EnableKillSwitch(ctx, opts); err != nil {
			return err
		}
		s.ksActive = true
		return nil
	}
	// Android needs a live tun from VpnService to hold traffic; acquire it (Flutter
	// starts VpnService before calling this RPC).
	if fd, err := s.VPN.OpenTun(ctx, opts); err == nil && fd >= 0 {
		s.VPN.Close(true)
	} else if err != nil && !strings.Contains(err.Error(), "not supported") {
		s.Log.W("vpn: Kill Switch tun hold unavailable: %v", err)
	}
	if err := s.VPN.EnableKillSwitch(ctx, opts); err != nil {
		s.Log.W("vpn: Kill Switch enable failed: %v", err)
		return err
	}
	s.ksActive = true
	s.Log.I("vpn: Kill Switch enabled")
	s.Emit("status", s.Engine.Status())
	return nil
}

// hasProfile reports whether there is a selected server, JSON subscription or
// user config that can be connected.
func (s *Service) hasProfile() bool {
	if sub := s.Store.SelectedSubscription(); sub != nil {
		if sub.IsJSON() || len(sub.Servers) > 0 {
			return true
		}
	}
	return strings.TrimSpace(s.Store.UserConfig()) != ""
}

// AutoStart performs boot-time auto-connect or Kill Switch activation from the
// persisted settings. It is used by Android's BootReceiver.
func (s *Service) AutoStart() {
	st := s.Store.Settings()
	if s.Engine.IsRunning() {
		s.Log.D("vpn: autostart skipped, already running")
		return
	}
	if !st.AutoConnectOnBoot && !st.KillSwitch {
		return
	}
	if st.AutoConnectOnBoot && s.hasProfile() {
		s.Log.I("vpn: auto-connect on boot")
		if err := s.Connect(); err != nil {
			s.Log.E("vpn: auto-connect on boot failed: %v", err)
		}
		return
	}
	if st.KillSwitch {
		s.Log.I("vpn: enabling Kill Switch on boot")
		if err := s.SetKillSwitch(true); err != nil {
			s.Log.W("vpn: Kill Switch on boot failed: %v", err)
		}
	}
}

// StartScheduler runs periodic subscription updates in the background.
func (s *Service) StartScheduler(ctx context.Context) {
	go func() {
		ticker := time.NewTicker(time.Minute)
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				s.runScheduledUpdate()
			}
		}
	}()
}

func (s *Service) runScheduledUpdate() {
	minutes := model.IntervalMinutes(s.Store.Settings().UpdateInterval)
	if minutes <= 0 {
		return
	}
	interval := time.Duration(minutes) * time.Minute
	now := time.Now().UnixMilli()
	for _, sub := range s.Store.Subscriptions() {
		if strings.TrimSpace(sub.URL) == "" {
			continue
		}
		last := sub.LastUpdateMillis
		if last == 0 {
			for _, srv := range sub.Servers {
				_ = srv
				break
			}
		}
		if last == 0 || now-last >= interval.Milliseconds() {
			s.Log.I("scheduler: auto-refreshing subscription %q", sub.Title)
			s.RefreshSubscription(sub.ID)
		}
	}
}
