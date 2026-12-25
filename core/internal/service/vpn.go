package service

import (
	"context"
	"encoding/json"
	"runtime"
	"strings"
	"time"

	"onebox/core/internal/model"
	"onebox/core/internal/store"
	"onebox/core/internal/vpn"
	"onebox/core/internal/xraycfg"
)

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
		if err := s.Engine.Start(full, -1, settings); err != nil {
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
	var mark uint32
	if runtime.GOOS == "linux" {
		mark = xraycfg.TunMark
	}
	full := xraycfg.WithTunMarked(cfg, opts.TunName, opts.MTU, withSocks, mark)
	if err := s.Engine.Start(full, fd, settings); err != nil {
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
