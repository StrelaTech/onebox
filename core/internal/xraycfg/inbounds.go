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

// WithSocksOn builds a proxy-mode config with a local socks inbound on port.
func WithSocksOn(base string, port int) string {
	return WithInbounds(base, []map[string]any{SocksInboundOn(port)})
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
