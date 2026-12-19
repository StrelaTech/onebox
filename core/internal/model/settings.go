package model

import (
	"strings"
)

// ConnectionMode selects how traffic is captured.
type ConnectionMode string

const (
	ModeTUN          ConnectionMode = "tun"
	ModeProxy        ConnectionMode = "proxy"
	ModeTUNPlusProxy ConnectionMode = "tun+proxy"
)

func ParseConnectionMode(s string) ConnectionMode {
	switch ConnectionMode(s) {
	case ModeProxy:
		return ModeProxy
	case ModeTUNPlusProxy:
		return ModeTUNPlusProxy
	default:
		return ModeTUN
	}
}

// PingMethod is the latency probe mode.
type PingMethod string

const (
	PingProxyGet  PingMethod = "get"
	PingProxyHead PingMethod = "head"
	PingTCP       PingMethod = "tcp"
	PingICMP      PingMethod = "icmp"
)

func ParsePingMethod(s string) PingMethod {
	switch PingMethod(s) {
	case PingTCP:
		return PingTCP
	case PingICMP:
		return PingICMP
	case PingProxyHead:
		return PingProxyHead
	default:
		return PingProxyGet
	}
}

// FragmentOptions configures TLS fragmentation.
type FragmentOptions struct {
	Enabled  bool   `json:"enabled"`
	Packets  string `json:"packets"`
	Length   string `json:"length"`
	Interval string `json:"interval"`
}

func DefaultFragment() FragmentOptions {
	return FragmentOptions{Packets: "tlshello", Length: "100-200", Interval: "10-20"}
}

// MuxOptions configures xray mux.
type MuxOptions struct {
	Enabled         bool `json:"enabled"`
	Concurrency     int  `json:"concurrency"`
	XUDPConcurrency int  `json:"xudpConcurrency"`
}

// NetworkOptions groups tunnel and config-builder options.
type NetworkOptions struct {
	MTU            int             `json:"mtu"`
	IPType         string          `json:"ipType"`
	Fragment       FragmentOptions `json:"fragment"`
	Mux            MuxOptions      `json:"mux"`
	IdleTimeoutSec int             `json:"idleTimeoutSec"`
	ExcludedRoutes string          `json:"excludedRoutes"`
}

const (
	DefaultMTU             = 1500
	MinMTU                 = 576
	MaxMTU                 = 9000
	DefaultIdleTimeoutSec  = 300
	MinIdleTimeoutSec      = 0
	MaxIdleTimeoutSec      = 86400
	DefaultPingTimeoutMS   = 5000
	DefaultPingTestURL     = "https://www.gstatic.com/generate_204"
	DefaultFragmentPackets = "tlshello"
)

// QueryStrategy converts the stored IP preference into dns.queryStrategy.
func (n NetworkOptions) QueryStrategy() string {
	switch n.IPType {
	case "ipv4":
		return "UseIPv4"
	case "ipv6":
		return "UseIPv6"
	default:
		return "UseIP"
	}
}

// Normalize clamps all network options to supported ranges.
func (n NetworkOptions) Normalize() NetworkOptions {
	n.MTU = clamp(n.MTU, MinMTU, MaxMTU)
	n.IdleTimeoutSec = clamp(n.IdleTimeoutSec, MinIdleTimeoutSec, MaxIdleTimeoutSec)
	switch n.IPType {
	case "ipv4", "ipv6", "auto":
	default:
		n.IPType = "auto"
	}
	if n.Fragment.Packets == "" {
		n.Fragment.Packets = "tlshello"
	}
	if n.Fragment.Length == "" {
		n.Fragment.Length = "100-200"
	}
	if n.Fragment.Interval == "" {
		n.Fragment.Interval = "10-20"
	}
	n.Mux.Concurrency = clamp(n.Mux.Concurrency, 1, 1024)
	n.Mux.XUDPConcurrency = clamp(n.Mux.XUDPConcurrency, 1, 1024)
	n.ExcludedRoutes = strings.TrimSpace(n.ExcludedRoutes)
	return n
}

func DefaultNetworkOptions() NetworkOptions {
	return NetworkOptions{
		MTU:            DefaultMTU,
		IPType:         "auto",
		Fragment:       DefaultFragment(),
		Mux:            MuxOptions{Concurrency: 8, XUDPConcurrency: 16},
		IdleTimeoutSec: DefaultIdleTimeoutSec,
	}.Normalize()
}

// Settings is the complete persistent application configuration.
type Settings struct {
	Language              string         `json:"language"`
	Theme                 string         `json:"theme"`
	FontScale             float64        `json:"fontScale"`
	Animations            bool           `json:"animations"`
	BlockAds              bool           `json:"blockAds"`
	AutoConnect           bool           `json:"autoConnect"`
	AutoConnectOnBoot     bool           `json:"autoConnectOnBoot"`
	KillSwitch            bool           `json:"killSwitch"`
	ConnectionMode        ConnectionMode `json:"connectionMode"`
	PingMethod            PingMethod     `json:"pingMethod"`
	PingTimeoutMs         int            `json:"pingTimeoutMs"`
	PingTestURL           string         `json:"pingTestUrl"`
	Network               NetworkOptions `json:"network"`
	LogRetention          string         `json:"logRetention"`
	SubscriptionUserAgent string         `json:"subscriptionUserAgent"`
	HappMode              bool           `json:"happMode"`
	ServerSort            string         `json:"serverSort"`
	UpdateInterval        string         `json:"updateInterval"`
	UserConfig            string         `json:"userConfig,omitempty"`
}

// DefaultSettings returns settings matching the old SettingsStore defaults.
func DefaultSettings() Settings {
	return Settings{
		Language:       "auto",
		Theme:          "system",
		FontScale:      1,
		Animations:     true,
		BlockAds:       true,
		ConnectionMode: ModeTUN,
		PingMethod:     PingProxyGet,
		PingTimeoutMs:  DefaultPingTimeoutMS,
		PingTestURL:    DefaultPingTestURL,
		Network:        DefaultNetworkOptions(),
		LogRetention:   "7d",
		HappMode:       true,
		ServerSort:     "subscription",
		UpdateInterval: "never",
	}
}

// Normalize repairs out-of-range values loaded from disk.
func (s Settings) Normalize() Settings {
	switch s.Language {
	case "auto", "ru", "en", "fa", "zh":
	default:
		s.Language = "auto"
	}
	switch s.Theme {
	case "system", "dark", "light", "green", "amoled":
	default:
		s.Theme = "system"
	}
	if s.FontScale < 0.85 {
		s.FontScale = 0.85
	}
	if s.FontScale > 1.3 {
		s.FontScale = 1.3
	}
	s.ConnectionMode = ParseConnectionMode(string(s.ConnectionMode))
	s.PingMethod = ParsePingMethod(string(s.PingMethod))
	s.PingTimeoutMs = clamp(s.PingTimeoutMs, 100, 30000)
	if strings.TrimSpace(s.PingTestURL) == "" {
		s.PingTestURL = DefaultPingTestURL
	}
	s.Network = s.Network.Normalize()
	switch s.LogRetention {
	case "forever", "1d", "3d", "7d", "14d", "30d":
	default:
		s.LogRetention = "7d"
	}
	switch s.ServerSort {
	case "subscription", "ping", "name":
	default:
		s.ServerSort = "subscription"
	}
	switch s.UpdateInterval {
	case "never", "30m", "60m", "2h", "6h", "12h", "24h":
	default:
		s.UpdateInterval = "never"
	}
	return s
}

// RetentionDays maps a log retention key to days (0 = forever).
func RetentionDays(key string) int {
	switch key {
	case "forever":
		return 0
	case "1d":
		return 1
	case "3d":
		return 3
	case "14d":
		return 14
	case "30d":
		return 30
	default:
		return 7
	}
}

// IntervalMinutes maps an update interval key to minutes (0 = never).
func IntervalMinutes(key string) int {
	switch key {
	case "30m":
		return 30
	case "60m":
		return 60
	case "2h":
		return 120
	case "6h":
		return 360
	case "12h":
		return 720
	case "24h":
		return 1440
	default:
		return 0
	}
}
