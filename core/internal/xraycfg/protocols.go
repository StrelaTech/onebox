package xraycfg

import (
	"strconv"
	"strings"

	"onebox/core/internal/model"
)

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
