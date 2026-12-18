package parse

import (
	"encoding/json"
	"strconv"
	"strings"

	"onebox/core/internal/model"
)

func looksLikeConfig(obj map[string]any) bool {
	for _, k := range []string{"outbounds", "inbounds", "log", "dns", "routing"} {
		if _, ok := obj[k]; ok {
			return true
		}
	}
	return false
}

func configName(obj map[string]any) *string {
	raw := strings.TrimSpace(str(obj, "remarks"))
	if raw == "" {
		raw = strings.TrimSpace(str(obj, "name"))
	}
	if raw == "" {
		return nil
	}
	return DecodeName(raw)
}

// ParseXrayConfig parses a full xray-core JSON config into a Server snapshot.
// It returns nil if no supported proxy (or freedom) outbound exists.
func ParseXrayConfig(raw string, name *string) *model.Server {
	var v any
	if err := json.Unmarshal([]byte(raw), &v); err != nil {
		return nil
	}
	obj := mapOf(v)
	if obj == nil {
		return nil
	}
	outbounds := sliceOf(obj["outbounds"])
	var proxy map[string]any
	for _, item := range outbounds {
		ob := mapOf(item)
		if ob == nil {
			continue
		}
		switch strings.ToLower(str(ob, "protocol")) {
		case "vless", "vmess", "trojan", "shadowsocks", "socks", "hysteria":
			proxy = ob
		}
		if proxy != nil {
			break
		}
	}

	nameVal := ""
	if name != nil {
		nameVal = strings.TrimSpace(*name)
	}
	if proxy == nil {
		found := false
		for _, item := range outbounds {
			ob := mapOf(item)
			if ob != nil && strings.EqualFold(str(ob, "protocol"), "freedom") {
				found = true
				break
			}
		}
		if !found {
			return nil
		}
		if nameVal == "" {
			nameVal = "Freedom"
		}
		s := newServer(model.ProtocolFreedom)
		s.ID = model.NewID()
		s.Name, s.Address, s.Port, s.JSON = nameVal, "direct", 0, raw
		res := s.WithExtractedFlag()
		return &res
	}

	protocolRaw := strings.ToLower(str(proxy, "protocol"))
	settings := mapOf(proxy["settings"])
	var address, credential, extra string
	var port int
	switch protocolRaw {
	case "vless", "vmess":
		vnext := sliceOf(settings["vnext"])
		if len(vnext) > 0 {
			dest := mapOf(vnext[0])
			address = str(dest, "address")
			port = intVal(dest, "port", -1)
			users := sliceOf(dest["users"])
			if len(users) > 0 {
				user := mapOf(users[0])
				credential = str(user, "id")
				if protocolRaw == "vless" {
					extra = str(user, "flow")
				} else if aid := intVal(user, "alterId", 0); aid > 0 {
					extra = strconv.Itoa(aid)
				}
			}
		}
	case "trojan", "shadowsocks":
		servers := sliceOf(settings["servers"])
		if len(servers) > 0 {
			server := mapOf(servers[0])
			address = str(server, "address")
			port = intVal(server, "port", -1)
			credential = str(server, "password")
			if protocolRaw == "shadowsocks" {
				extra = str(server, "method")
			}
		}
	case "socks":
		servers := sliceOf(settings["servers"])
		if len(servers) > 0 {
			server := mapOf(servers[0])
			address = str(server, "address")
			port = intVal(server, "port", -1)
			users := sliceOf(server["users"])
			if len(users) > 0 {
				user := mapOf(users[0])
				credential = str(user, "user")
				extra = str(user, "pass")
			}
		}
	case "hysteria":
		version := intVal(settings, "version", 0)
		if version == 2 || str(settings, "version") == "2" {
			address = str(settings, "address")
			port = intVal(settings, "port", -1)
			stream := mapOf(proxy["streamSettings"])
			credential = str(mapOf(stream["hysteriaSettings"]), "auth")
		}
	}
	address = strings.TrimSpace(address)
	if address == "" || port < 1 || port > 65535 {
		return nil
	}

	stream := mapOf(proxy["streamSettings"])
	network := str(stream, "network")
	if network == "" {
		network = "tcp"
	}
	security := str(stream, "security")
	if security == "" {
		security = "none"
	}
	tls := mapOf(stream["tlsSettings"])
	reality := mapOf(stream["realitySettings"])
	sni := str(reality, "serverName")
	if sni == "" {
		sni = str(tls, "serverName")
	}
	fp := str(tls, "fingerprint")
	if fp == "" {
		fp = str(reality, "fingerprint")
	}
	alpn := ""
	if list := sliceOf(tls["alpn"]); len(list) > 0 {
		parts := []string{}
		for _, a := range list {
			if s, ok := a.(string); ok && s != "" {
				parts = append(parts, s)
			}
		}
		alpn = strings.Join(parts, ", ")
	} else {
		alpn = str(tls, "alpn")
	}
	path := ""
	if ws := mapOf(stream["wsSettings"]); str(ws, "path") != "" {
		path = str(ws, "path")
	} else if hu := mapOf(stream["httpupgradeSettings"]); str(hu, "path") != "" {
		path = str(hu, "path")
	} else {
		path = str(mapOf(stream["splithttpSettings"]), "path")
	}
	host := ""
	switch str(stream, "network") {
	case "ws":
		ws := mapOf(stream["wsSettings"])
		host = str(ws, "host")
		if host == "" {
			headers := mapOf(ws["headers"])
			if list := sliceOf(headers["Host"]); len(list) > 0 {
				if h, ok := list[0].(string); ok {
					host = h
				}
			}
			if host == "" {
				host = str(headers, "Host")
			}
		}
	case "httpupgrade":
		host = str(mapOf(stream["httpupgradeSettings"]), "host")
	case "splithttp", "xhttp":
		host = str(mapOf(stream["splithttpSettings"]), "host")
	}
	if host == "" {
		tcp := mapOf(stream["tcpSettings"])
		req := mapOf(tcp["request"])
		headers := mapOf(req["headers"])
		if list := sliceOf(headers["Host"]); len(list) > 0 {
			if h, ok := list[0].(string); ok {
				host = h
			}
		}
	}

	if nameVal == "" {
		nameVal = address + ":" + strconv.Itoa(port)
	}
	s := model.Server{
		ID: model.NewID(), Name: nameVal, Protocol: parseProtocolName(protocolRaw),
		Address: address, Port: port, Credential: credential, Extra: extra,
		Network: network, Security: security, SNI: sni, ALPN: alpn,
		Fingerprint: fp, PublicKey: str(reality, "publicKey"),
		ShortID: str(reality, "shortId"), SpiderX: str(reality, "spiderX"),
		Path: path, Host: host, ServiceName: str(mapOf(stream["grpcSettings"]), "serviceName"),
		AllowInsecure: boolVal(tls, "allowInsecure", false), JSON: raw,
	}
	res := s.WithExtractedFlag()
	return &res
}
