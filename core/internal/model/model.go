// Package model contains the data types shared by the OneBox core service.
package model

import (
	"crypto/rand"
	"fmt"
	"regexp"
	"strings"
)

// Protocol is a proxy protocol understood by the xray-core builder.
type Protocol string

const (
	ProtocolVLESS       Protocol = "VLESS"
	ProtocolVMess       Protocol = "VMESS"
	ProtocolTrojan      Protocol = "TROJAN"
	ProtocolShadowsocks Protocol = "SHADOWSOCKS"
	ProtocolSOCKS       Protocol = "SOCKS"
	ProtocolHysteria2   Protocol = "HYSTERIA2"
	ProtocolFreedom     Protocol = "FREEDOM"
	ProtocolUnknown     Protocol = "UNKNOWN"
)

func (p Protocol) DisplayName() string {
	switch p {
	case ProtocolVLESS:
		return "VLESS"
	case ProtocolVMess:
		return "VMess"
	case ProtocolTrojan:
		return "Trojan"
	case ProtocolShadowsocks:
		return "Shadowsocks"
	case ProtocolSOCKS:
		return "SOCKS"
	case ProtocolHysteria2:
		return "Hysteria2"
	case ProtocolFreedom:
		return "Freedom"
	default:
		return "?"
	}
}

func (p Protocol) IsDirect() bool { return p == ProtocolFreedom }

// NewID returns a random RFC 4122 version 4 UUID.
func NewID() string {
	var b [16]byte
	if _, err := rand.Read(b[:]); err != nil {
		// crypto/rand failing is practically impossible; keep the app usable.
		return "00000000-0000-4000-8000-000000000000"
	}
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	return fmt.Sprintf("%08x-%04x-%04x-%04x-%012x", b[0:4], b[4:6], b[6:8], b[8:10], b[10:16])
}

// Server is one proxy endpoint, either parsed from a share link or kept as a
// provider JSON snapshot (JSON field).
type Server struct {
	ID            string   `json:"id"`
	Name          string   `json:"name"`
	Protocol      Protocol `json:"protocol"`
	Address       string   `json:"address"`
	Port          int      `json:"port"`
	Credential    string   `json:"credential"`
	Extra         string   `json:"extra"`
	Network       string   `json:"network"`
	Security      string   `json:"security"`
	SNI           string   `json:"sni"`
	ALPN          string   `json:"alpn"`
	Fingerprint   string   `json:"fingerprint"`
	PublicKey     string   `json:"publicKey"`
	ShortID       string   `json:"shortId"`
	SpiderX       string   `json:"spiderX"`
	Path          string   `json:"path"`
	Host          string   `json:"host"`
	ServiceName   string   `json:"serviceName"`
	ObfsPassword  string   `json:"obfsPassword"`
	AllowInsecure bool     `json:"allowInsecure"`
	RawURL        string   `json:"rawUrl"`
	JSON          string   `json:"json"`
	Flag          string   `json:"flag"`
}

// Endpoint is the human-readable address:port (or "direct").
func (s Server) Endpoint() string {
	if s.Protocol.IsDirect() {
		return "direct"
	}
	return fmt.Sprintf("%s:%d", s.Address, s.Port)
}

var whitespaceRe = regexp.MustCompile(`\s+`)

func isRegionalIndicator(r rune) bool { return r >= 0x1F1E6 && r <= 0x1F1FF }

// ExtractFlag returns the first regional-indicator pair in raw or "".
func ExtractFlag(raw string) string {
	runes := []rune(raw)
	for i := 0; i+1 < len(runes); i++ {
		if isRegionalIndicator(runes[i]) && isRegionalIndicator(runes[i+1]) {
			return string(runes[i : i+2])
		}
	}
	return ""
}

// RemoveFlag strips all emoji flags and edge separators from raw.
func RemoveFlag(raw string) string {
	runes := []rune(raw)
	var b strings.Builder
	for i := 0; i < len(runes); {
		if isRegionalIndicator(runes[i]) && i+1 < len(runes) && isRegionalIndicator(runes[i+1]) {
			i += 2
			continue
		}
		b.WriteRune(runes[i])
		i++
	}
	out := strings.TrimSpace(whitespaceRe.ReplaceAllString(b.String(), " "))
	out = strings.Trim(out, "-|·—–:_ ")
	out = strings.TrimSpace(whitespaceRe.ReplaceAllString(out, " "))
	return out
}

// FlagEmoji returns the stored flag, otherwise extracts one from Name.
func (s Server) FlagEmoji() string {
	if strings.TrimSpace(s.Flag) != "" {
		return s.Flag
	}
	return ExtractFlag(s.Name)
}

// NameWithoutFlag returns the display name without a flag emoji.
func (s Server) NameWithoutFlag() string { return RemoveFlag(s.Name) }

// WithExtractedFlag moves a flag emoji out of Name into Flag.
func (s Server) WithExtractedFlag() Server {
	extracted := ExtractFlag(s.Name)
	if extracted == "" {
		return s
	}
	name := RemoveFlag(s.Name)
	if name == "" {
		name = s.Name
	}
	s.Name = name
	if strings.TrimSpace(s.Flag) == "" {
		s.Flag = extracted
	}
	return s
}

// SameServer reports whether two servers describe the same connection.
func (s Server) SameServerAs(o Server) bool {
	return s.Protocol == o.Protocol && s.Address == o.Address && s.Port == o.Port && s.Credential == o.Credential
}

// DistinctServers removes duplicate connection entries preserving order. JSON
// snapshot servers are never collapsed into each other.
func DistinctServers(list []Server) []Server {
	out := make([]Server, 0, len(list))
	for _, s := range list {
		if strings.TrimSpace(s.JSON) != "" {
			out = append(out, s)
			continue
		}
		dup := false
		for _, u := range out {
			if u.SameServerAs(s) {
				dup = true
				break
			}
		}
		if !dup {
			out = append(out, s)
		}
	}
	return out
}

// Subscription is a group of servers (URL subscription or manual collection).
type Subscription struct {
	ID               string   `json:"id"`
	Title            string   `json:"title"`
	Description      string   `json:"description"`
	UsedBytes        *int64   `json:"usedBytes"`
	TrafficLimit     *int64   `json:"trafficLimitBytes"`
	ExpireAtMillis   *int64   `json:"expireAtMillis"`
	Servers          []Server `json:"servers"`
	SelectedServerID string   `json:"selectedServerId"`
	JSON             string   `json:"json,omitempty"`
	URL              string   `json:"url,omitempty"`
	LastUpdateMillis int64    `json:"lastUpdateMillis"`
}

const ServersID = "local"

func (s Subscription) IsJSON() bool { return strings.TrimSpace(s.JSON) != "" }

// SelectedServer returns the active server (falling back to the first one).
func (s Subscription) SelectedServer() *Server {
	for i := range s.Servers {
		if s.Servers[i].ID == s.SelectedServerID {
			return &s.Servers[i]
		}
	}
	if len(s.Servers) > 0 {
		return &s.Servers[0]
	}
	return nil
}

// SubscriptionMeta is metadata parsed from subscription HTTP headers.
type SubscriptionMeta struct {
	Title             *string
	Announce          *string
	UploadBytes       *int64
	DownloadBytes     *int64
	TotalBytes        *int64
	ExpireAtMillis    *int64
	UpdateIntervalHrs *int
}

func (m SubscriptionMeta) UsedBytes() *int64 {
	if m.UploadBytes == nil && m.DownloadBytes == nil {
		return nil
	}
	var total int64
	if m.UploadBytes != nil {
		total += *m.UploadBytes
	}
	if m.DownloadBytes != nil {
		total += *m.DownloadBytes
	}
	return &total
}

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
		BlockAds:       true,
		ConnectionMode: ModeTUN,
		PingMethod:     PingProxyGet,
		PingTimeoutMs:  DefaultPingTimeoutMS,
		PingTestURL:    DefaultPingTestURL,
		Network:        DefaultNetworkOptions(),
		LogRetention:   "7d",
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

// VPN status types.
const (
	StatusStopped  = "stopped"
	StatusStarting = "starting"
	StatusRunning  = "running"
	StatusError    = "error"
)

// Ping result states.
const (
	PingInProgress = "in_progress"
	PingOK         = "ok"
	PingFailed     = "failed"
)

// PingState is one server's latency probe state.
type PingState struct {
	State  string `json:"state"`
	Millis int64  `json:"millis,omitempty"`
	Reason string `json:"reason,omitempty"`
}

// VpnStatus is the core state exposed to the UI.
type VpnStatus struct {
	State   string `json:"state"`
	Message string `json:"message,omitempty"`
}

// Import result reasons.
const (
	ReasonInsecureURL  = "INSECURE_URL"
	ReasonInvalidURL   = "INVALID_URL"
	ReasonNetwork      = "NETWORK"
	ReasonEmptyContent = "EMPTY_CONTENT"
	ReasonUnrecognized = "UNRECOGNIZED_CONTENT"
	ReasonNoNewServers = "NO_NEW_SERVERS"
)

// ImportResult is returned by import operations.
type ImportResult struct {
	OK           bool          `json:"ok"`
	Reason       string        `json:"reason,omitempty"`
	Subscription *Subscription `json:"subscription,omitempty"`
	Created      bool          `json:"created,omitempty"`
	ServersCount int           `json:"serversCount,omitempty"`
	ServersAdded int           `json:"serversAdded,omitempty"`
}

func clamp(v, lo, hi int) int {
	if v < lo {
		return lo
	}
	if v > hi {
		return hi
	}
	return v
}
