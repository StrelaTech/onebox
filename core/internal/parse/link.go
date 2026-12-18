package parse

import (
	"errors"
	"fmt"
	"net"
	"net/url"
	"strconv"
	"strings"

	"onebox/core/internal/model"
)

func newServer(protocol model.Protocol) model.Server {
	return model.Server{ID: model.NewID(), Protocol: protocol, Network: "tcp", Security: "none"}
}

func queryMap(u *url.URL) map[string]string {
	out := map[string]string{}
	for k, v := range u.Query() {
		if len(v) > 0 {
			out[k] = v[0]
		} else {
			out[k] = ""
		}
	}
	return out
}

func fragmentName(u *url.URL, host string, port int) string {
	if name := DecodeName(u.Fragment); name != nil && *name != "" {
		return *name
	}
	return fmt.Sprintf("%s:%d", host, port)
}

// ParseLink parses one proxy share link.
func ParseLink(raw string) (model.Server, error) {
	u := strings.TrimSpace(raw)
	if u == "" {
		return model.Server{}, errors.New("пустая ссылка")
	}
	idx := strings.Index(u, "://")
	if idx <= 0 {
		return model.Server{}, errors.New("нет схемы (://)")
	}
	scheme := strings.ToLower(u[:idx])
	normalized := scheme + u[idx:]
	var srv model.Server
	var err error
	switch scheme {
	case "vless":
		srv, err = parseVless(normalized)
	case "vmess":
		srv, err = parseVmess(normalized)
	case "trojan":
		srv, err = parseTrojan(normalized)
	case "ss":
		srv, err = parseShadowsocks(normalized)
	case "socks", "socks5":
		srv, err = parseSocks(normalized)
	case "hy2", "hysteria2":
		srv, err = parseHysteria2(normalized)
	case "freedom", "direct":
		srv, err = parseFreedom(normalized)
	default:
		return model.Server{}, fmt.Errorf("неизвестная схема: %s", scheme)
	}
	if err != nil {
		return model.Server{}, err
	}
	return srv.WithExtractedFlag(), nil
}

// ParseMany parses non-empty link lines, skipping malformed entries.
func ParseMany(text string) []model.Server {
	out := []model.Server{}
	for _, line := range strings.Split(text, "\n") {
		line = strings.TrimSpace(line)
		if line == "" || !strings.Contains(line, "://") {
			continue
		}
		if s, err := ParseLink(line); err == nil {
			out = append(out, s)
		}
	}
	return out
}

func parsePort(u *url.URL) int {
	if p, err := strconv.Atoi(u.Port()); err == nil {
		return p
	}
	return 0
}

func parseHostPort(value string) (string, int, error) {
	v := strings.TrimSuffix(strings.TrimSpace(value), "/")
	if strings.HasPrefix(v, "[") {
		end := strings.IndexByte(v, ']')
		if end < 0 {
			return "", 0, errors.New("некорректный IPv6 адрес")
		}
		host := v[1:end]
		port, err := strconv.Atoi(strings.TrimPrefix(v[end+1:], ":"))
		if err != nil {
			return "", 0, errors.New("нет порта")
		}
		return host, port, nil
	}
	sep := strings.LastIndexByte(v, ':')
	if sep < 0 {
		return "", 0, errors.New("нет порта")
	}
	port, err := strconv.Atoi(v[sep+1:])
	if err != nil {
		return "", 0, errors.New("некорректный порт")
	}
	return v[:sep], port, nil
}

func valueOr(v, def string) string {
	if v == "" {
		return def
	}
	return v
}

// ValidateSubscriptionURL validates and normalizes a subscription URL. Only
// https:// is accepted; plaintext http:// returns a specific reason.
func ValidateSubscriptionURL(raw string) (string, string) {
	text := strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(strings.TrimPrefix(raw, "\uFEFF")), ""))
	if text == "" {
		return "", model.ReasonInvalidURL
	}
	idx := strings.Index(text, "://")
	if idx < 0 {
		return "", model.ReasonInvalidURL
	}
	scheme := strings.ToLower(text[:idx])
	switch scheme {
	case "http":
		return "", model.ReasonInsecureURL
	case "https":
	default:
		return "", model.ReasonInvalidURL
	}
	u, err := url.Parse(text)
	if err != nil || u.Hostname() == "" {
		return "", model.ReasonInvalidURL
	}
	return text, ""
}

// SubscriptionHost extracts the host from a subscription URL, if any.
func SubscriptionHost(raw string) string {
	u, err := url.Parse(strings.TrimSpace(raw))
	if err != nil {
		return ""
	}
	return u.Hostname()
}

// IsIPLiteral reports whether s is an IPv4 or IPv6 literal (not a hostname).
func IsIPLiteral(s string) bool {
	if net.ParseIP(s) != nil {
		return true
	}
	return false
}
