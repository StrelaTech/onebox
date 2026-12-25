// Package service coordinates store, engine, platform VPN, imports and pings.
package service

import (
	"net/http"
	"strings"
	"sync"
	"time"

	"onebox/core/internal/engine"
	"onebox/core/internal/logx"
	"onebox/core/internal/model"
	"onebox/core/internal/store"
	"onebox/core/internal/vpn"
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
	ProviderPings          map[string]model.PingState `json:"providerPings"`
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

	hwidOnce  sync.Once
	hwidValue string

	autoMu    sync.Mutex
	autoTimer *time.Timer

	providerPingMu sync.Mutex
	providerPings  map[string]model.PingState
}

// New creates the service rooted at dataDir.
func New(dataDir string, log *logx.Logger, tunSocket, xrayBin string) (*Service, error) {
	st, err := store.Open(dataDir)
	if err != nil {
		return nil, err
	}
	eng := engine.New(dataDir, log, xrayBin)
	s := &Service{
		Store:         st,
		Engine:        eng,
		VPN:           vpn.New(log, tunSocket),
		Log:           log,
		httpClient:    newSubscriptionHTTPClient(),
		providerPings: map[string]model.PingState{},
	}
	eng.SetCallbacks(func(st model.VpnStatus) {
		s.Emit("status", st)
	}, func(id string, ps model.PingState) {
		s.Emit("ping", map[string]any{"serverId": id, "state": ps})
		s.scheduleAutoSelect()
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

// UserAgent returns the User-Agent sent with subscription requests.
func (s *Service) UserAgent() string {
	return s.subscriptionHeaders()["User-Agent"]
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
		ProviderPings:          s.ProviderPings(),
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
	if saved.AutoSelectServer {
		s.scheduleAutoSelect()
	}
	return saved
}

// RefreshGeoIP re-downloads the GeoIP dataset selected in settings.
func (s *Service) RefreshGeoIP() error {
	return s.Engine.RefreshGeoIP(s.Store.Settings())
}

// RefreshGeoSite re-downloads the GeoSite dataset selected in settings.
func (s *Service) RefreshGeoSite() error {
	return s.Engine.RefreshGeoSite(s.Store.Settings())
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
