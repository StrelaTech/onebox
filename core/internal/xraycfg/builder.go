// Package xraycfg builds xray-core JSON configurations from servers and
// injects inbound listeners (tun/socks).
package xraycfg

import (
	"encoding/json"
	"net"
	"strconv"
	"strings"

	"onebox/core/internal/model"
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

func protocolSupportsFragment(p model.Protocol) bool {
	return p == model.ProtocolVLESS || p == model.ProtocolVMess || p == model.ProtocolTrojan
}

func protocolSupportsMux(p model.Protocol) bool {
	return p == model.ProtocolVLESS || p == model.ProtocolVMess || p == model.ProtocolTrojan
}

func applyMux(outbound map[string]any, mux model.MuxOptions) {
	outbound["mux"] = map[string]any{
		"enabled":         true,
		"concurrency":     mux.Concurrency,
		"xudpConcurrency": mux.XUDPConcurrency,
	}
}

func applyDialerProxy(outbound map[string]any) {
	stream, ok := outbound["streamSettings"].(map[string]any)
	if !ok {
		stream = map[string]any{}
		outbound["streamSettings"] = stream
	}
	sockopt, ok := stream["sockopt"].(map[string]any)
	if !ok {
		sockopt = map[string]any{}
		stream["sockopt"] = sockopt
	}
	sockopt["dialerProxy"] = "fragment"
}

func fragmentOutbound(f model.FragmentOptions) map[string]any {
	return map[string]any{
		"protocol": "freedom",
		"tag":      "fragment",
		"settings": map[string]any{
			"fragment": map[string]any{
				"packets":  f.Packets,
				"length":   f.Length,
				"interval": f.Interval,
			},
		},
	}
}

// Build creates the xray config for a server. A provider JSON snapshot is
// returned untouched.
func Build(server model.Server, blockAds bool, network model.NetworkOptions) string {
	if strings.TrimSpace(server.JSON) != "" {
		return server.JSON
	}
	network = network.Normalize()
	var main map[string]any
	switch server.Protocol {
	case model.ProtocolVLESS:
		main = buildVless(server)
	case model.ProtocolVMess:
		main = buildVmess(server)
	case model.ProtocolTrojan:
		main = buildTrojan(server)
	case model.ProtocolShadowsocks:
		main = buildShadowsocks(server)
	case model.ProtocolSOCKS:
		main = buildSocks(server)
	case model.ProtocolHysteria2:
		main = buildHysteria(server)
	default:
		main = map[string]any{"protocol": "freedom"}
	}
	main["tag"] = "proxy"
	if network.Mux.Enabled && protocolSupportsMux(server.Protocol) {
		applyMux(main, network.Mux)
	}
	useFragment := network.Fragment.Enabled && protocolSupportsFragment(server.Protocol)
	if useFragment {
		applyDialerProxy(main)
	}
	outbounds := []any{
		main,
		map[string]any{"protocol": "freedom", "tag": "direct"},
		map[string]any{"protocol": "blackhole", "tag": "block"},
	}
	if useFragment {
		outbounds = append(outbounds, fragmentOutbound(network.Fragment))
	}

	root := map[string]any{
		"log":       map[string]any{"loglevel": "warning"},
		"outbounds": outbounds,
		"dns": map[string]any{
			"servers":       []any{"1.1.1.1", "8.8.8.8"},
			"queryStrategy": network.QueryStrategy(),
		},
		"routing": routing(blockAds, network),
	}
	if network.IdleTimeoutSec >= 0 {
		root["policy"] = map[string]any{
			"levels": map[string]any{
				"0": map[string]any{"connIdle": network.IdleTimeoutSec},
			},
		}
	}
	b, err := json.MarshalIndent(root, "", "  ")
	if err != nil {
		return "{}"
	}
	return string(b)
}

func routing(blockAds bool, network model.NetworkOptions) map[string]any {
	rules := []any{}
	if excluded := NormalizeExcludedRoutes(network.ExcludedRoutes); len(excluded) > 0 {
		ips := make([]any, len(excluded))
		for i, r := range excluded {
			ips[i] = r
		}
		rules = append(rules, map[string]any{
			"type": "field", "ip": ips, "outboundTag": "direct",
		})
	}
	rules = append(rules, map[string]any{
		"type": "field",
		"ip": []any{
			"127.0.0.0/8", "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16",
			"169.254.0.0/16", "::1/128", "fc00::/7", "fe80::/10",
		},
		"outboundTag": "direct",
	})
	if blockAds {
		rules = append(rules, map[string]any{
			"type": "field",
			"domain": []any{
				"domain:doubleclick.net", "domain:googleadservices.com",
				"domain:googlesyndication.com", "domain:google-analytics.com",
				"domain:adservice.google.com", "domain:app-measurement.com",
			},
			"outboundTag": "block",
		})
	}
	return map[string]any{
		"domainStrategy": "IPIfNonMatch",
		"rules":          rules,
	}
}

func splitList(s string) []any {
	parts := strings.Split(s, ",")
	out := make([]any, 0, len(parts))
	for _, p := range parts {
		out = append(out, strings.TrimSpace(p))
	}
	return out
}

func buildVless(p model.Server) map[string]any {
	user := map[string]any{"id": p.Credential, "encryption": "none"}
	if p.Extra != "" {
		user["flow"] = p.Extra
	}
	return map[string]any{
		"protocol": "vless",
		"settings": map[string]any{
			"vnext": []any{
				map[string]any{
					"address": p.Address, "port": p.Port,
					"users": []any{user},
				},
			},
		},
		"streamSettings": buildStream(p),
	}
}

func buildVmess(p model.Server) map[string]any {
	aid, _ := strconv.Atoi(p.Extra)
	return map[string]any{
		"protocol": "vmess",
		"settings": map[string]any{
			"vnext": []any{
				map[string]any{
					"address": p.Address, "port": p.Port,
					"users": []any{
						map[string]any{"id": p.Credential, "alterId": aid, "security": "auto"},
					},
				},
			},
		},
		"streamSettings": buildStream(p),
	}
}

func buildTrojan(p model.Server) map[string]any {
	return map[string]any{
		"protocol": "trojan",
		"settings": map[string]any{
			"servers": []any{
				map[string]any{"address": p.Address, "port": p.Port, "password": p.Credential},
			},
		},
		"streamSettings": buildStream(p),
	}
}

func buildShadowsocks(p model.Server) map[string]any {
	return map[string]any{
		"protocol": "shadowsocks",
		"settings": map[string]any{
			"servers": []any{
				map[string]any{
					"address": p.Address, "port": p.Port,
					"method": p.Extra, "password": p.Credential,
				},
			},
		},
	}
}

func buildSocks(p model.Server) map[string]any {
	server := map[string]any{"address": p.Address, "port": p.Port}
	if p.Credential != "" {
		server["users"] = []any{map[string]any{"user": p.Credential, "pass": p.Extra}}
	}
	return map[string]any{
		"protocol": "socks",
		"settings": map[string]any{"servers": []any{server}},
	}
}

func buildHysteria(p model.Server) map[string]any {
	stream := map[string]any{
		"network":  "hysteria",
		"security": "tls",
		"hysteriaSettings": map[string]any{
			"version": 2,
		},
	}
	if p.Credential != "" {
		stream["hysteriaSettings"].(map[string]any)["auth"] = p.Credential
	}
	if p.ObfsPassword != "" {
		stream["finalmask"] = map[string]any{
			"udp": []any{
				map[string]any{
					"type":     "salamander",
					"settings": map[string]any{"password": p.ObfsPassword},
				},
			},
		}
	}
	tls := map[string]any{}
	if p.SNI != "" {
		tls["serverName"] = p.SNI
	}
	if p.AllowInsecure {
		tls["allowInsecure"] = true
	}
	if p.ALPN != "" {
		tls["alpn"] = splitList(p.ALPN)
	}
	stream["tlsSettings"] = tls
	return map[string]any{
		"protocol": "hysteria",
		"settings": map[string]any{
			"version": 2, "address": p.Address, "port": p.Port,
		},
		"streamSettings": stream,
	}
}

func buildStream(p model.Server) map[string]any {
	netw := p.Network
	if netw == "" {
		netw = "tcp"
	}
	security := p.Security
	if security == "" {
		security = "none"
	}
	stream := map[string]any{"network": netw, "security": security}
	switch netw {
	case "ws":
		ws := map[string]any{"path": valueOr(p.Path, "/")}
		if p.Host != "" {
			ws["host"] = p.Host
		}
		stream["wsSettings"] = ws
	case "grpc":
		stream["grpcSettings"] = map[string]any{"serviceName": p.ServiceName}
	case "httpupgrade":
		hu := map[string]any{"path": valueOr(p.Path, "/")}
		if p.Host != "" {
			hu["host"] = p.Host
		}
		stream["httpupgradeSettings"] = hu
	case "splithttp", "xhttp":
		sh := map[string]any{"path": valueOr(p.Path, "/")}
		if p.Host != "" {
			sh["host"] = p.Host
		}
		stream["splithttpSettings"] = sh
	case "tcp":
		if p.Host != "" && p.Security == "none" {
			stream["tcpSettings"] = map[string]any{
				"header": map[string]any{
					"type": "http",
					"request": map[string]any{
						"headers": map[string]any{"Host": []any{p.Host}},
					},
				},
			}
		}
	}
	switch p.Security {
	case "tls":
		tls := map[string]any{}
		if p.SNI != "" {
			tls["serverName"] = p.SNI
		}
		if p.ALPN != "" {
			tls["alpn"] = splitList(p.ALPN)
		}
		if p.Fingerprint != "" {
			tls["fingerprint"] = p.Fingerprint
		}
		if p.Host != "" && netw == "ws" {
			tls["allowInsecure"] = false
		}
		stream["tlsSettings"] = tls
	case "reality":
		rs := map[string]any{}
		if p.SNI != "" {
			rs["serverName"] = p.SNI
		}
		if p.PublicKey != "" {
			rs["publicKey"] = p.PublicKey
		}
		if p.ShortID != "" {
			rs["shortId"] = p.ShortID
		}
		if p.Fingerprint != "" {
			rs["fingerprint"] = p.Fingerprint
		}
		if p.SpiderX != "" {
			rs["spiderX"] = p.SpiderX
		}
		stream["realitySettings"] = rs
	}
	return stream
}

func valueOr(v, def string) string {
	if v == "" {
		return def
	}
	return v
}

// SocksInbound returns the local 127.0.0.1:10808 socks inbound.
func SocksInbound() map[string]any {
	return map[string]any{
		"listen": "127.0.0.1", "port": 10808, "protocol": "socks",
		"settings": map[string]any{"udp": true},
	}
}

// TunInbound returns a tun inbound with the given interface name and MTU.
func TunInbound(name string, mtu int) map[string]any {
	return map[string]any{
		"protocol": "tun",
		"settings": map[string]any{"name": name, "MTU": mtu},
	}
}

// WithInbounds replaces the inbounds array of base with the given inbounds,
// keeping outbounds, DNS, routing and all other fields intact.
func WithInbounds(base string, inbounds []map[string]any) string {
	obj := map[string]any{}
	if err := json.Unmarshal([]byte(base), &obj); err != nil {
		obj = map[string]any{}
	}
	arr := make([]any, len(inbounds))
	for i, in := range inbounds {
		arr[i] = in
	}
	obj["inbounds"] = arr
	if _, ok := obj["dns"]; !ok {
		obj["dns"] = map[string]any{"servers": []any{"1.1.1.1", "8.8.8.8"}}
	}
	b, err := json.MarshalIndent(obj, "", "  ")
	if err != nil {
		return "{}"
	}
	return string(b)
}

// WithSocks builds a proxy-mode config with only the local socks inbound.
func WithSocks(base string) string {
	return WithInbounds(base, []map[string]any{SocksInbound()})
}

// WithTun builds a tun-mode config, optionally with the local socks inbound.
func WithTun(base, name string, mtu int, withSocks bool) string {
	inbounds := []map[string]any{TunInbound(name, mtu)}
	if withSocks {
		inbounds = append(inbounds, SocksInbound())
	}
	return WithInbounds(base, inbounds)
}

// DefaultConfig is the fallback local socks -> freedom config.
const DefaultConfig = `{
  "log": { "loglevel": "warning" },
  "inbounds": [
    { "listen": "127.0.0.1", "port": 10808, "protocol": "socks", "settings": { "udp": true } }
  ],
  "outbounds": [ { "protocol": "freedom" } ]
}`
