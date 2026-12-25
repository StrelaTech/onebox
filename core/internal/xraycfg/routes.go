package xraycfg

import (
	"net"
	"strconv"
	"strings"
)

// NormalizeExcludedRoutes parses a user list of IPs/CIDRs, dropping junk.
func NormalizeExcludedRoutes(raw string) []string {
	fields := strings.FieldsFunc(raw, func(r rune) bool {
		return r == ',' || r == ';' || r == '\n' || r == '\r' || r == '\t' || r == ' '
	})
	out := make([]string, 0, len(fields))
	for _, token := range fields {
		token = strings.TrimSpace(token)
		if token == "" {
			continue
		}
		token = strings.TrimSuffix(token, "/")
		if norm, ok := normalizeRoute(token); ok {
			out = append(out, norm)
		}
	}
	return out
}

func normalizeRoute(token string) (string, bool) {
	address := token
	prefix := -1
	if i := strings.IndexByte(token, '/'); i >= 0 {
		address = token[:i]
		n, err := strconv.Atoi(token[i+1:])
		if err != nil || n < 0 {
			return "", false
		}
		prefix = n
	}
	if strings.Contains(address, ":") {
		ip := net.ParseIP(address)
		if ip == nil || ip.To4() != nil {
			return "", false
		}
		if prefix > 128 {
			return "", false
		}
		if prefix < 0 {
			return address + "/128", true
		}
		return address + "/" + strconv.Itoa(prefix), true
	}
	parts := strings.Split(address, ".")
	if len(parts) != 4 {
		return "", false
	}
	for _, p := range parts {
		if p == "" {
			return "", false
		}
		n, err := strconv.Atoi(p)
		if err != nil || n < 0 || n > 255 {
			return "", false
		}
	}
	if prefix > 32 {
		return "", false
	}
	if prefix < 0 {
		return address + "/32", true
	}
	return address + "/" + strconv.Itoa(prefix), true
}

// splitRouteTokens splits user-entered domain/IP lists on common separators.
func splitRouteTokens(raw string) []string {
	fields := strings.FieldsFunc(raw, func(r rune) bool {
		return r == ',' || r == ';' || r == '\n' || r == '\r' || r == '\t' || r == ' '
	})
	out := make([]string, 0, len(fields))
	for _, token := range fields {
		token = strings.TrimSpace(token)
		if token != "" {
			out = append(out, token)
		}
	}
	return out
}

// NormalizeDomainRules converts a user list of domains into xray domain rule
// entries. IP/CIDR tokens are returned separately so callers can put them into
// the ip field.
func NormalizeDomainRules(raw string) (domains []string, ips []string) {
	for _, token := range splitRouteTokens(raw) {
		lower := strings.ToLower(token)
		if strings.HasPrefix(lower, "domain:") || strings.HasPrefix(lower, "full:") ||
			strings.HasPrefix(lower, "regexp:") || strings.HasPrefix(lower, "geosite:") ||
			strings.HasPrefix(lower, "ext:") {
			domains = append(domains, token)
			continue
		}
		if norm, ok := normalizeRoute(strings.TrimSuffix(token, "/")); ok {
			ips = append(ips, norm)
			continue
		}
		host := strings.TrimSuffix(strings.TrimPrefix(token, "."), ".")
		if host != "" {
			domains = append(domains, "domain:"+host)
		}
	}
	return domains, ips
}
