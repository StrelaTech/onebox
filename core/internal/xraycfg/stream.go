package xraycfg

import (
	"onebox/core/internal/model"
)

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
