package parse

import (
	"encoding/json"
	"strconv"
	"strings"

	"onebox/core/internal/model"
)

// JSONConfig is one xray-core JSON config extracted by ImportDetector.
type JSONConfig struct {
	JSON string  `json:"json"`
	Name *string `json:"name,omitempty"`
}

// ImportContent is the detected content: either servers or xray JSON configs.
type ImportContent struct {
	Servers []model.Server
	Configs []JSONConfig
}

func mapOf(v any) map[string]any {
	if m, ok := v.(map[string]any); ok {
		return m
	}
	return nil
}

func sliceOf(v any) []any {
	if a, ok := v.([]any); ok {
		return a
	}
	return nil
}

func str(m map[string]any, key string) string {
	if m == nil {
		return ""
	}
	v, ok := m[key]
	if !ok || v == nil {
		return ""
	}
	switch t := v.(type) {
	case string:
		return t
	case float64:
		if t == float64(int64(t)) {
			return strconv.FormatInt(int64(t), 10)
		}
		return strconv.FormatFloat(t, 'f', -1, 64)
	case bool:
		if t {
			return "true"
		}
		return "false"
	default:
		return ""
	}
}

func intVal(m map[string]any, key string, def int) int {
	if m == nil {
		return def
	}
	v, ok := m[key]
	if !ok || v == nil {
		return def
	}
	switch t := v.(type) {
	case float64:
		return int(t)
	case string:
		if n, err := strconv.Atoi(strings.TrimSpace(t)); err == nil {
			return n
		}
	case json.Number:
		if n, err := t.Int64(); err == nil {
			return int(n)
		}
	}
	return def
}

func boolVal(m map[string]any, key string, def bool) bool {
	if m == nil {
		return def
	}
	v, ok := m[key]
	if !ok || v == nil {
		return def
	}
	switch t := v.(type) {
	case bool:
		return t
	case string:
		return strings.EqualFold(t, "true")
	case float64:
		return t != 0
	}
	return def
}

func parseProtocolName(raw string) model.Protocol {
	name := strings.ToUpper(strings.TrimSpace(raw))
	if name == "SS" {
		name = "SHADOWSOCKS"
	}
	if name == "SOCKS5" {
		name = "SOCKS"
	}
	switch model.Protocol(name) {
	case model.ProtocolVLESS:
		return model.ProtocolVLESS
	case model.ProtocolVMess:
		return model.ProtocolVMess
	case model.ProtocolTrojan:
		return model.ProtocolTrojan
	case model.ProtocolShadowsocks:
		return model.ProtocolShadowsocks
	case model.ProtocolSOCKS:
		return model.ProtocolSOCKS
	case "HYSTERIA", "HYSTERIA2":
		return model.ProtocolHysteria2
	case model.ProtocolFreedom:
		return model.ProtocolFreedom
	}
	return model.ProtocolUnknown
}

// ParseServerJSON parses a flat application server object.
func ParseServerJSON(obj map[string]any) *model.Server {
	if obj == nil {
		return nil
	}
	protocol := parseProtocolName(str(obj, "protocol"))
	address := strings.TrimSpace(str(obj, "address"))
	if address == "" {
		if protocol.IsDirect() {
			address = "direct"
		} else {
			return nil
		}
	}
	port, _ := strconv.Atoi(strings.TrimSpace(str(obj, "port")))
	if !protocol.IsDirect() && (port < 1 || port > 65535) {
		return nil
	}
	id := strings.TrimSpace(str(obj, "id"))
	if id == "" {
		id = model.NewID()
	}
	name := strings.TrimSpace(str(obj, "name"))
	if name == "" {
		if protocol.IsDirect() {
			name = "Freedom"
		} else {
			name = address + ":" + strconv.Itoa(port)
		}
	}
	network := str(obj, "network")
	if network == "" {
		network = "tcp"
	}
	security := str(obj, "security")
	if security == "" {
		security = "none"
	}
	s := model.Server{
		ID: id, Name: name, Protocol: protocol, Address: address, Port: port,
		Credential: str(obj, "credential"), Extra: str(obj, "extra"),
		Network: network, Security: security, SNI: str(obj, "sni"),
		ALPN: str(obj, "alpn"), Fingerprint: str(obj, "fingerprint"),
		PublicKey: str(obj, "publicKey"), ShortID: str(obj, "shortId"),
		SpiderX: str(obj, "spiderX"), Path: str(obj, "path"), Host: str(obj, "host"),
		ServiceName: str(obj, "serviceName"), ObfsPassword: str(obj, "obfsPassword"),
		AllowInsecure: boolVal(obj, "allowInsecure", false),
		RawURL:        str(obj, "rawUrl"), JSON: str(obj, "json"), Flag: str(obj, "flag"),
	}
	s = s.WithExtractedFlag()
	return &s
}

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

func stripCodeFence(text string) string {
	if !strings.HasPrefix(text, "```") {
		return text
	}
	idx := strings.IndexByte(text, '\n')
	if idx < 0 {
		return text
	}
	body := text[idx+1:]
	if i := strings.LastIndex(body, "```"); i >= 0 {
		body = body[:i]
	}
	return strings.TrimSpace(body)
}

type parsedJSON struct {
	configs []JSONConfig
	servers []model.Server
}

func jsonSingle(text string) parsedJSON {
	var v any
	if err := json.Unmarshal([]byte(text), &v); err != nil {
		return parsedJSON{}
	}
	obj := mapOf(v)
	if obj == nil {
		return parsedJSON{}
	}
	_, hasRemarks := obj["remarks"]
	if looksLikeConfig(obj) || hasRemarks {
		return parsedJSON{configs: []JSONConfig{{JSON: text, Name: configName(obj)}}}
	}
	if s := ParseServerJSON(obj); s != nil {
		return parsedJSON{servers: []model.Server{*s}}
	}
	return parsedJSON{}
}

func jsonArray(text string) parsedJSON {
	var v any
	if err := json.Unmarshal([]byte(text), &v); err != nil {
		return parsedJSON{}
	}
	// Distinguish a JSON array from any other value.
	if _, ok := v.([]any); !ok {
		return parsedJSON{}
	}
	arr := v.([]any)
	var configs []JSONConfig
	var servers []model.Server
	for _, item := range arr {
		var obj map[string]any
		switch t := item.(type) {
		case map[string]any:
			obj = t
		case string:
			var inner any
			if json.Unmarshal([]byte(t), &inner) == nil {
				obj = mapOf(inner)
			}
		}
		if obj == nil {
			continue
		}
		_, hasRemarks := obj["remarks"]
		if looksLikeConfig(obj) || hasRemarks {
			b, _ := json.Marshal(obj)
			configs = append(configs, JSONConfig{JSON: string(b), Name: configName(obj)})
		} else if s := ParseServerJSON(obj); s != nil {
			servers = append(servers, *s)
		}
	}
	return parsedJSON{configs: configs, servers: servers}
}

func jsonContent(text string) *ImportContent {
	var parsed parsedJSON
	if strings.HasPrefix(text, "[") {
		parsed = jsonArray(text)
	} else {
		parsed = jsonSingle(text)
	}
	if len(parsed.configs) > 0 {
		return &ImportContent{Configs: parsed.configs}
	}
	if len(parsed.servers) > 0 {
		return &ImportContent{Servers: parsed.servers}
	}
	return nil
}

// DetectImport detects JSON configs/servers, share links or base64-wrapped
// content in arbitrary pasted text.
func DetectImport(raw string) *ImportContent {
	return detectImport(raw, 0)
}

const maxDetectDepth = 3

func detectImport(raw string, depth int) *ImportContent {
	text := strings.TrimSpace(stripCodeFence(strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(raw), "\uFEFF"))))
	if text == "" {
		return nil
	}
	if strings.HasPrefix(text, "{") || strings.HasPrefix(text, "[") {
		if c := jsonContent(text); c != nil {
			return c
		}
	}
	if servers := ParseMany(text); len(servers) > 0 {
		return &ImportContent{Servers: servers}
	}
	if depth >= maxDetectDepth {
		return nil
	}
	decoded := DecodeBase64OrNull(text)
	if decoded == nil {
		return nil
	}
	return detectImport(*decoded, depth+1)
}

// ParseSubscriptionHeaders parses Profile-Title, Announce,
// Subscription-Userinfo and Profile-Update-Interval.
func ParseSubscriptionHeaders(headers map[string]string) model.SubscriptionMeta {
	lower := map[string]string{}
	for k, v := range headers {
		lower[strings.ToLower(k)] = strings.TrimSpace(v)
	}
	meta := model.SubscriptionMeta{}
	if v, ok := lower["profile-title"]; ok {
		meta.Title = DecodeName(v)
	}
	if v, ok := lower["announce"]; ok {
		meta.Announce = DecodeName(v)
	}
	userinfo := lower["subscription-userinfo"]
	if userinfo != "" {
		fields := map[string]int64{}
		for _, part := range strings.FieldsFunc(userinfo, func(r rune) bool {
			return r == ';' || r == ',' || r == ' '
		}) {
			kv := strings.SplitN(strings.TrimSpace(part), "=", 2)
			if len(kv) != 2 {
				continue
			}
			key := strings.ToLower(strings.TrimSpace(kv[0]))
			if _, exists := fields[key]; exists {
				continue
			}
			if n, err := strconv.ParseInt(strings.TrimSpace(kv[1]), 10, 64); err == nil {
				fields[key] = n
			}
		}
		if v, ok := fields["upload"]; ok {
			meta.UploadBytes = &v
		}
		if v, ok := fields["download"]; ok {
			meta.DownloadBytes = &v
		}
		if v, ok := fields["total"]; ok && v > 0 {
			meta.TotalBytes = &v
		}
		if v, ok := fields["expire"]; ok {
			ms := v * 1000
			meta.ExpireAtMillis = &ms
		}
	}
	if v, ok := lower["profile-update-interval"]; ok {
		if n, err := strconv.Atoi(v); err == nil && n >= 1 && n <= 24*30 {
			meta.UpdateIntervalHrs = &n
		}
	}
	return meta
}
