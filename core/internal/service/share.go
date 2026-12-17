package service

import (
	"bytes"
	"compress/gzip"
	"encoding/base64"
	"encoding/json"
	"io"

	"onebox/core/internal/model"
	"onebox/core/internal/parse"
)

const sharePrefix = "onebox1:"

// ShareEntry is one shared item: URL subscription or manual servers.
type ShareEntry struct {
	URL     string
	Servers []model.Server
}

// ShareEncode encodes all subscriptions for QR sharing.
func ShareEncode(subs []model.Subscription) string {
	entries := make([]any, 0, len(subs))
	for _, sub := range subs {
		item := map[string]any{}
		if sub.URL != "" {
			item["u"] = sub.URL
			entries = append(entries, item)
			continue
		}
		if sub.Title != "" {
			item["t"] = sub.Title
		}
		servers := make([]any, 0, len(sub.Servers))
		for _, srv := range sub.Servers {
			servers = append(servers, encodeShareServer(srv))
		}
		if len(servers) > 0 {
			item["s"] = servers
		}
		if sub.JSON != "" {
			item["j"] = sub.JSON
		}
		if _, ok1 := item["s"]; ok1 {
			entries = append(entries, item)
		} else if _, ok2 := item["j"]; ok2 {
			entries = append(entries, item)
		}
	}
	if len(entries) == 0 {
		return ""
	}
	root := map[string]any{"v": 1, "s": entries}
	raw, _ := json.Marshal(root)
	var buf bytes.Buffer
	zw := gzip.NewWriter(&buf)
	_, _ = zw.Write(raw)
	_ = zw.Close()
	return sharePrefix + base64.RawURLEncoding.EncodeToString(buf.Bytes())
}

func encodeShareServer(s model.Server) map[string]any {
	if s.RawURL != "" {
		return map[string]any{"r": s.RawURL}
	}
	if s.JSON != "" {
		obj := map[string]any{"j": s.JSON}
		if s.Name != "" {
			obj["n"] = s.Name
		}
		return obj
	}
	obj := map[string]any{"p": string(s.Protocol), "a": s.Address, "o": s.Port}
	if s.Name != "" {
		obj["n"] = s.Name
	}
	if s.Credential != "" {
		obj["c"] = s.Credential
	}
	if s.Extra != "" {
		obj["e"] = s.Extra
	}
	if s.Network != "tcp" && s.Network != "" {
		obj["net"] = s.Network
	}
	if s.Security != "none" && s.Security != "" {
		obj["sec"] = s.Security
	}
	if s.SNI != "" {
		obj["sni"] = s.SNI
	}
	if s.ALPN != "" {
		obj["alpn"] = s.ALPN
	}
	if s.Fingerprint != "" {
		obj["fp"] = s.Fingerprint
	}
	if s.PublicKey != "" {
		obj["pk"] = s.PublicKey
	}
	if s.ShortID != "" {
		obj["sid"] = s.ShortID
	}
	if s.SpiderX != "" {
		obj["spx"] = s.SpiderX
	}
	if s.Path != "" {
		obj["path"] = s.Path
	}
	if s.Host != "" {
		obj["host"] = s.Host
	}
	if s.ServiceName != "" {
		obj["svc"] = s.ServiceName
	}
	if s.ObfsPassword != "" {
		obj["obfs"] = s.ObfsPassword
	}
	if s.AllowInsecure {
		obj["ins"] = true
	}
	if s.Flag != "" {
		obj["fl"] = s.Flag
	}
	return obj
}

// ShareDecode decodes a OneBox QR payload; nil means unrecognized/corrupt.
func ShareDecode(payload string) []ShareEntry {
	text := trimSpace(payload)
	if len(text) < len(sharePrefix) || !equalFoldASCII(text[:len(sharePrefix)], sharePrefix) {
		return nil
	}
	encoded := text[len(sharePrefix):]
	if encoded == "" {
		return nil
	}
	compressed, err := base64.RawURLEncoding.DecodeString(encoded)
	if err != nil {
		// tolerate padding
		compressed, err = base64.URLEncoding.DecodeString(encoded)
		if err != nil {
			return nil
		}
	}
	zr, err := gzip.NewReader(bytes.NewReader(compressed))
	if err != nil {
		return nil
	}
	raw, err := io.ReadAll(zr)
	_ = zr.Close()
	if err != nil {
		return nil
	}
	var root map[string]any
	if err := json.Unmarshal(raw, &root); err != nil {
		return nil
	}
	if intVal(root["v"]) != 1 {
		return nil
	}
	arr, _ := root["s"].([]any)
	var out []ShareEntry
	for _, item := range arr {
		obj, _ := item.(map[string]any)
		if obj == nil {
			continue
		}
		if u := asString(obj["u"]); u != "" {
			out = append(out, ShareEntry{URL: u})
			continue
		}
		var servers []model.Server
		if arr, ok := obj["s"].([]any); ok {
			for _, sv := range arr {
				if so, ok := sv.(map[string]any); ok {
					if srv := decodeShareServer(so); srv != nil {
						servers = append(servers, *srv)
					}
				}
			}
		}
		if j := asString(obj["j"]); j != "" {
			name := asString(obj["t"])
			var np *string
			if name != "" {
				np = &name
			}
			if srv := parse.ParseXrayConfig(j, np); srv != nil {
				servers = append(servers, *srv)
			}
		}
		if len(servers) > 0 {
			out = append(out, ShareEntry{Servers: servers})
		}
	}
	if len(out) == 0 {
		return nil
	}
	return out
}

func decodeShareServer(obj map[string]any) *model.Server {
	if r := asString(obj["r"]); r != "" {
		if s, err := parse.ParseLink(r); err == nil {
			return &s
		}
		return nil
	}
	if j := asString(obj["j"]); j != "" {
		var np *string
		if n := asString(obj["n"]); n != "" {
			np = &n
		}
		return parse.ParseXrayConfig(j, np)
	}
	address := asString(obj["a"])
	if address == "" {
		return nil
	}
	protocol := model.ProtocolUnknown
	switch asString(obj["p"]) {
	case string(model.ProtocolVLESS):
		protocol = model.ProtocolVLESS
	case string(model.ProtocolVMess):
		protocol = model.ProtocolVMess
	case string(model.ProtocolTrojan):
		protocol = model.ProtocolTrojan
	case string(model.ProtocolShadowsocks):
		protocol = model.ProtocolShadowsocks
	case string(model.ProtocolSOCKS):
		protocol = model.ProtocolSOCKS
	case string(model.ProtocolHysteria2):
		protocol = model.ProtocolHysteria2
	case string(model.ProtocolFreedom):
		protocol = model.ProtocolFreedom
	}
	port := intVal(obj["o"])
	name := asString(obj["n"])
	if name == "" {
		name = address + ":" + itoa(port)
	}
	network := asString(obj["net"])
	if network == "" {
		network = "tcp"
	}
	security := asString(obj["sec"])
	if security == "" {
		security = "none"
	}
	s := model.Server{
		ID: model.NewID(), Name: name, Protocol: protocol, Address: address, Port: port,
		Credential: asString(obj["c"]), Extra: asString(obj["e"]),
		Network: network, Security: security, SNI: asString(obj["sni"]),
		ALPN: asString(obj["alpn"]), Fingerprint: asString(obj["fp"]),
		PublicKey: asString(obj["pk"]), ShortID: asString(obj["sid"]),
		SpiderX: asString(obj["spx"]), Path: asString(obj["path"]),
		Host: asString(obj["host"]), ServiceName: asString(obj["svc"]),
		ObfsPassword: asString(obj["obfs"]), AllowInsecure: boolVal(obj["ins"]),
		Flag: asString(obj["fl"]),
	}
	return &s
}
