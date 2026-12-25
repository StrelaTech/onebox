package xraycfg

import (
	"encoding/json"
)

// SocksInbound returns the local 127.0.0.1:10808 socks inbound.
func SocksInbound() map[string]any {
	return SocksInboundOn(10808)
}

// SocksInboundOn returns a local 127.0.0.1:<port> socks inbound.
func SocksInboundOn(port int) map[string]any {
	return map[string]any{
		"listen": "127.0.0.1", "port": port, "protocol": "socks",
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
		obj["dns"] = map[string]any{"servers": defaultDNSServers()}
	}
	b, err := json.MarshalIndent(obj, "", "  ")
	if err != nil {
		return "{}"
	}
	return string(b)
}

func defaultDNSServers() []any {
	return []any{"https://1.1.1.1/dns-query", "https://8.8.8.8/dns-query"}
}

// withDNSIntercept routes all port-53 traffic entering the tunnel to xray's
// built-in DNS module via a dns-out outbound. Plain UDP DNS through some proxy
// servers times out, whereas xray's configured DoH/TCP resolvers keep working.
func withDNSIntercept(base string) string {
	obj := map[string]any{}
	if err := json.Unmarshal([]byte(base), &obj); err != nil {
		return base
	}
	const dnsOutTag = "dns-out"
	outbounds, _ := obj["outbounds"].([]any)
	hasDNSOutbound := false
	for _, item := range outbounds {
		if ob, ok := item.(map[string]any); ok && ob["tag"] == dnsOutTag {
			hasDNSOutbound = true
			break
		}
	}
	if !hasDNSOutbound {
		outbounds = append(outbounds, map[string]any{
			"tag":      dnsOutTag,
			"protocol": "dns",
		})
		obj["outbounds"] = outbounds
	}

	routing, _ := obj["routing"].(map[string]any)
	if routing == nil {
		routing = map[string]any{}
	}
	rules, _ := routing["rules"].([]any)
	hasDNSRule := false
	for _, item := range rules {
		rule, ok := item.(map[string]any)
		if !ok || rule["outboundTag"] != dnsOutTag {
			continue
		}
		switch v := rule["port"].(type) {
		case string:
			if v == "53" {
				hasDNSRule = true
			}
		case float64:
			if v == 53 {
				hasDNSRule = true
			}
		}
	}
	if !hasDNSRule {
		rule := map[string]any{
			"type":        "field",
			"port":        "53",
			"outboundTag": dnsOutTag,
		}
		rules = append([]any{rule}, rules...)
		routing["rules"] = rules
	}
	obj["routing"] = routing

	b, err := json.MarshalIndent(obj, "", "  ")
	if err != nil {
		return base
	}
	return string(b)
}

// WithSocks builds a proxy-mode config with only the local socks inbound.
func WithSocks(base string) string {
	return WithInbounds(base, []map[string]any{SocksInbound()})
}

// WithSocksOn builds a proxy-mode config with a local socks inbound on port.
func WithSocksOn(base string, port int) string {
	return WithInbounds(base, []map[string]any{SocksInboundOn(port)})
}

// TunMark is the fwmark applied to xray outbound sockets in TUN mode so the
// Linux policy-routing rules keep xray's own traffic outside the tunnel.
const TunMark uint32 = 20290

// WithTun builds a tun-mode config, optionally with the local socks inbound.
func WithTun(base, name string, mtu int, withSocks bool) string {
	return WithTunMarked(base, name, mtu, withSocks, 0)
}

// WithTunMarked builds a tun-mode config and marks all dialing outbounds with
// mark so they can bypass the tunnel routing table.
func WithTunMarked(base, name string, mtu int, withSocks bool, mark uint32) string {
	inbounds := []map[string]any{TunInbound(name, mtu)}
	if withSocks {
		inbounds = append(inbounds, SocksInbound())
	}
	out := withDNSIntercept(WithInbounds(base, inbounds))
	if mark == 0 {
		return out
	}
	return withOutboundMark(out, mark)
}

func withOutboundMark(base string, mark uint32) string {
	obj := map[string]any{}
	if err := json.Unmarshal([]byte(base), &obj); err != nil {
		return base
	}
	outbounds, _ := obj["outbounds"].([]any)
	for i, item := range outbounds {
		ob, ok := item.(map[string]any)
		if !ok || ob["protocol"] == "dns" {
			continue
		}
		stream, ok := ob["streamSettings"].(map[string]any)
		if !ok {
			stream = map[string]any{}
			ob["streamSettings"] = stream
		}
		sockopt, ok := stream["sockopt"].(map[string]any)
		if !ok {
			sockopt = map[string]any{}
			stream["sockopt"] = sockopt
		}
		sockopt["mark"] = mark
		outbounds[i] = ob
	}
	obj["outbounds"] = outbounds
	b, err := json.MarshalIndent(obj, "", "  ")
	if err != nil {
		return base
	}
	return string(b)
}

// DefaultConfig is the fallback local socks -> freedom config.
const DefaultConfig = `{
  "log": { "loglevel": "warning" },
  "inbounds": [
    { "listen": "127.0.0.1", "port": 10808, "protocol": "socks", "settings": { "udp": true } }
  ],
  "outbounds": [ { "protocol": "freedom" } ]
}`
