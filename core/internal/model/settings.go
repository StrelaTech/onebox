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
	DirectDomains  string          `json:"directDomains"`
	ProxyDomains   string          `json:"proxyDomains"`
	ProxyIPs       string          `json:"proxyIps"`
	DirectApps     []string        `json:"directApps"`
	ProxyApps      []string        `json:"proxyApps"`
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
	n.DirectDomains = strings.TrimSpace(n.DirectDomains)
	n.ProxyDomains = strings.TrimSpace(n.ProxyDomains)
	n.ProxyIPs = strings.TrimSpace(n.ProxyIPs)
	n.DirectApps = trimUnique(n.DirectApps)
	n.ProxyApps = trimUnique(n.ProxyApps)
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

// GeoIPSource is a user-defined geoip.dat URL.
type GeoIPSource struct {
	ID   string `json:"id"`
	Name string `json:"name"`
	URL  string `json:"url"`
}

// Built-in GeoIP/GeoSite dataset identifiers.
const (
	GeoIPV2Fly          = "v2fly"
	GeoIPLoyalsoldier   = "loyalsoldier"
	GeoSiteV2Fly        = "v2fly"
	GeoSiteLoyalsoldier = "loyalsoldier"
)

// Settings is the complete persistent application configuration.
type Settings struct {
	Language              string         `json:"language"`
	Theme                 string         `json:"theme"`
	FontScale             float64        `json:"fontScale"`
	Animations            bool           `json:"animations"`
	SimplifiedBottomBar   bool           `json:"simplifiedBottomBar"`
	BlockAds              bool           `json:"blockAds"`
	AutoConnect           bool           `json:"autoConnect"`
	AutoConnectOnBoot     bool           `json:"autoConnectOnBoot"`
	KillSwitch            bool           `json:"killSwitch"`
	ConnectionMode        ConnectionMode `json:"connectionMode"`
	PingMethod            PingMethod     `json:"pingMethod"`
	PingHTTPMode          string         `json:"pingHttpMode"`
	PingTimeoutMs         int            `json:"pingTimeoutMs"`
	PingTestURL           string         `json:"pingTestUrl"`
	Network               NetworkOptions `json:"network"`
	LogRetention          string         `json:"logRetention"`
	SubscriptionUserAgent string         `json:"subscriptionUserAgent"`
	HappMode              bool           `json:"happMode"`
	ServerSort            string         `json:"serverSort"`
	UpdateInterval        string         `json:"updateInterval"`
	AutoSelectServer      bool           `json:"autoSelectServer"`
	OnlySubscriptionID    string         `json:"onlySubscriptionId"`
	ExcludedSubscriptions []string       `json:"excludedSubscriptions"`
	ExcludedServers       []string       `json:"excludedServers"`
	SendHwid              bool           `json:"sendHwid"`
	IgnoredMetadata       []string       `json:"ignoredMetadata"`
	GeoIPProvider         string         `json:"geoipProvider"`
	GeoIPCustom           []GeoIPSource  `json:"geoipCustom"`
	GeoSiteProvider       string         `json:"geositeProvider"`
	GeoSiteCustom         []GeoIPSource  `json:"geositeCustom"`
	UserConfig            string         `json:"userConfig,omitempty"`
}

// Metadata keys that can be ignored when applying subscription headers.
const (
	MetadataTitle          = "title"
	MetadataDescription    = "description"
	MetadataTraffic        = "traffic"
	MetadataExpiry         = "expiry"
	MetadataUpdateInterval = "updateInterval"
	MetadataSupportURL     = "supportUrl"
	MetadataWebPageURL     = "webPageUrl"
)

var defaultUpdateInterval = "6h"

// DefaultSettings returns settings matching the old SettingsStore defaults.
func DefaultSettings() Settings {
	return Settings{
		Language:         "auto",
		Theme:            "system",
		FontScale:        1,
		Animations:       true,
		BlockAds:         true,
		ConnectionMode:   ModeTUN,
		PingMethod:       PingProxyGet,
		PingHTTPMode:     "default",
		PingTimeoutMs:    DefaultPingTimeoutMS,
		PingTestURL:      DefaultPingTestURL,
		Network:          DefaultNetworkOptions(),
		LogRetention:     "7d",
		HappMode:         true,
		ServerSort:       "subscription",
		UpdateInterval:   defaultUpdateInterval,
		AutoSelectServer: true,
		SendHwid:         true,
		GeoIPProvider:    GeoIPV2Fly,
		GeoSiteProvider:  GeoSiteLoyalsoldier,
	}
}

func validMetadataKey(key string) bool {
	switch key {
	case MetadataTitle, MetadataDescription, MetadataTraffic, MetadataExpiry,
		MetadataUpdateInterval, MetadataSupportURL, MetadataWebPageURL:
		return true
	}
	return false
}

// IgnoresMetadata reports whether a subscription metadata key is disabled.
func (s Settings) IgnoresMetadata(key string) bool {
	for _, k := range s.IgnoredMetadata {
		if k == key {
			return true
		}
	}
	return false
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
	switch s.PingHTTPMode {
	case "default", "double", "keep-alive":
	default:
		s.PingHTTPMode = "default"
	}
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
		s.UpdateInterval = defaultUpdateInterval
	}
	s.OnlySubscriptionID = strings.TrimSpace(s.OnlySubscriptionID)
	s.ExcludedSubscriptions = trimUnique(s.ExcludedSubscriptions)
	s.ExcludedServers = trimUnique(s.ExcludedServers)
	if s.HappMode {
		// HWID must always be sent when masquerading as Happ.
		s.SendHwid = true
	}
	ignored := make([]string, 0, len(s.IgnoredMetadata))
	seen := map[string]bool{}
	for _, k := range s.IgnoredMetadata {
		k = strings.TrimSpace(k)
		if !validMetadataKey(k) || seen[k] {
			continue
		}
		seen[k] = true
		ignored = append(ignored, k)
	}
	s.IgnoredMetadata = ignored
	s.GeoIPProvider, s.GeoIPCustom = normalizeGeoSelection(
		s.GeoIPProvider,
		s.GeoIPCustom,
		GeoIPV2Fly,
		map[string]bool{GeoIPV2Fly: true, GeoIPLoyalsoldier: true},
	)
	s.GeoSiteProvider, s.GeoSiteCustom = normalizeGeoSelection(
		s.GeoSiteProvider,
		s.GeoSiteCustom,
		GeoSiteLoyalsoldier,
		map[string]bool{GeoSiteV2Fly: true, GeoSiteLoyalsoldier: true},
	)
	return s
}

func normalizeGeoSelection(provider string, custom []GeoIPSource, defaultProvider string, builtins map[string]bool) (string, []GeoIPSource) {
	provider = strings.TrimSpace(provider)
	out := make([]GeoIPSource, 0, len(custom))
	seenIDs := map[string]bool{}
	seenURLs := map[string]bool{}
	for _, src := range custom {
		src.ID = strings.TrimSpace(src.ID)
		src.Name = strings.TrimSpace(src.Name)
		src.URL = strings.TrimSpace(src.URL)
		if src.URL == "" || seenURLs[src.URL] {
			continue
		}
		if src.ID == "" || seenIDs[src.ID] || builtins[src.ID] {
			src.ID = customGeoID(src.URL, seenIDs)
		}
		if src.Name == "" {
			src.Name = src.URL
		}
		seenIDs[src.ID] = true
		seenURLs[src.URL] = true
		out = append(out, src)
	}
	if !builtins[provider] {
		found := false
		for _, src := range out {
			if src.ID == provider {
				found = true
				break
			}
		}
		if !found {
			provider = defaultProvider
		}
	}
	return provider, out
}

func customGeoID(url string, seen map[string]bool) string {
	// Stable, short identifier derived from the URL.
	const alphabet = "abcdefghijklmnopqrstuvwxyz0123456789"
	var hash uint32 = 2166136261
	for i := 0; i < len(url); i++ {
		hash ^= uint32(url[i])
		hash *= 16777619
	}
	base := "custom-"
	for i := 0; i < 6; i++ {
		base += string(alphabet[hash%uint32(len(alphabet))])
		hash /= uint32(len(alphabet))
	}
	id := base
	for n := 2; seen[id]; n++ {
		id = base + "-" + strconvItoa(n)
	}
	return id
}

func strconvItoa(n int) string {
	if n == 0 {
		return "0"
	}
	var buf [20]byte
	i := len(buf)
	for n > 0 {
		i--
		buf[i] = byte('0' + n%10)
		n /= 10
	}
	return string(buf[i:])
}

func trimUnique(in []string) []string {
	if len(in) == 0 {
		return nil
	}
	out := make([]string, 0, len(in))
	seen := map[string]bool{}
	for _, v := range in {
		v = strings.TrimSpace(v)
		if v == "" || seen[v] {
			continue
		}
		seen[v] = true
		out = append(out, v)
	}
	return out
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
