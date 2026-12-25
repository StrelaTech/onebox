// Package xraycfg builds xray-core JSON configurations from servers and
// injects inbound listeners (tun/socks).
package xraycfg

import (
	"encoding/json"
	"strings"

	"onebox/core/internal/model"
)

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

func anySlice(list []string) []any {
	out := make([]any, len(list))
	for i, v := range list {
		out[i] = v
	}
	return out
}

func routing(blockAds bool, network model.NetworkOptions) map[string]any {
	rules := []any{}
	proxyDomains, proxyDomainIPs := NormalizeDomainRules(network.ProxyDomains)
	proxyIPs := append(proxyDomainIPs, NormalizeExcludedRoutes(network.ProxyIPs)...)
	if len(proxyDomains) > 0 {
		rules = append(rules, map[string]any{
			"type": "field", "domain": anySlice(proxyDomains), "outboundTag": "proxy",
		})
	}
	if len(proxyIPs) > 0 {
		rules = append(rules, map[string]any{
			"type": "field", "ip": anySlice(proxyIPs), "outboundTag": "proxy",
		})
	}
	directDomains, directDomainIPs := NormalizeDomainRules(network.DirectDomains)
	if len(directDomains) > 0 {
		rules = append(rules, map[string]any{
			"type": "field", "domain": anySlice(directDomains), "outboundTag": "direct",
		})
	}
	directIPs := append(NormalizeExcludedRoutes(network.ExcludedRoutes), directDomainIPs...)
	if len(directIPs) > 0 {
		rules = append(rules, map[string]any{
			"type": "field", "ip": anySlice(directIPs), "outboundTag": "direct",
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
