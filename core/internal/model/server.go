package model

import (
	"fmt"
	"regexp"
	"strings"
)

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
