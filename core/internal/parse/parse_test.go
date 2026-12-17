package parse

import (
	"encoding/base64"
	"testing"

	"onebox/core/internal/model"
)

func TestDecodeName(t *testing.T) {
	cases := map[string]string{
		"base64:SGVsbG8=":                      "Hello",
		"Base64:SGVsbG8=":                      "Hello",
		"base64:SGVsbG8%3D":                    "Hello",
		"%D0%9F%D1%80%D0%B8%D0%B2%D0%B5%D1%82": "Привет",
		"%25D0%259F%25D1%2580%25D0%25B8%25D0%25B2%25D0%25B5%25D1%2582": "Привет",
		"Simple Name":      "Simple Name",
		"Мой сервер":       "Мой сервер",
		"Скидка 50%!":      "Скидка 50%!",
		"base64:@@@":       "@@@",
		"0JE-INCj0LfQtdC7": "Б> Узел",
	}
	for in, want := range cases {
		got := DecodeName(in)
		if got == nil || *got != want {
			t.Errorf("DecodeName(%q) = %v, want %q", in, got, want)
		}
	}
	enc := base64.StdEncoding.EncodeToString([]byte("Моя подписка"))
	if got := DecodeName(enc); got == nil || *got != "Моя подписка" {
		t.Errorf("bare base64 = %v", got)
	}
	for _, in := range []string{"", "   ", "base64:", "BASE64: "} {
		if got := DecodeName(in); got != nil {
			t.Errorf("DecodeName(%q) = %q, want nil", in, *got)
		}
	}
}

func TestParseVless(t *testing.T) {
	s, err := ParseLink("vless://b831381d-6324-4d53-ad4f-8cda48b30811@example.com:443?type=ws&security=tls&sni=foo.com&path=%2Fws&host=foo.com#Мой%20сервер")
	if err != nil {
		t.Fatal(err)
	}
	if s.Protocol != model.ProtocolVLESS || s.Address != "example.com" || s.Port != 443 ||
		s.Credential != "b831381d-6324-4d53-ad4f-8cda48b30811" || s.Network != "ws" ||
		s.Security != "tls" || s.SNI != "foo.com" || s.Path != "/ws" || s.Name != "Мой сервер" {
		t.Fatalf("unexpected server: %+v", s)
	}
}

func TestParseFlag(t *testing.T) {
	s, err := ParseLink("vless://b831381d-6324-4d53-ad4f-8cda48b30811@flag.example.com:443?type=ws#🇩🇪%20Berlin")
	if err != nil {
		t.Fatal(err)
	}
	if s.Flag != "🇩🇪" || s.FlagEmoji() != "🇩🇪" || s.Name != "Berlin" || s.NameWithoutFlag() != "Berlin" {
		t.Fatalf("flag not extracted: %+v", s)
	}
}

func TestParseVmess(t *testing.T) {
	jsonText := `{"add":"vm.example.com","port":"8443","id":"a3482e88-6865-4d3b-a5f3-35e3b0e8c3d4","ps":"VMTest","net":"ws","tls":"tls","host":"cdn.example.com","path":"/ray"}`
	s, err := ParseLink("vmess://" + base64.StdEncoding.EncodeToString([]byte(jsonText)))
	if err != nil {
		t.Fatal(err)
	}
	if s.Protocol != model.ProtocolVMess || s.Address != "vm.example.com" || s.Port != 8443 ||
		s.Name != "VMTest" || s.Network != "ws" || s.Security != "tls" || s.Path != "/ray" {
		t.Fatalf("unexpected vmess: %+v", s)
	}
}

func TestParseShadowsocksSocksHysteriaFreedom(t *testing.T) {
	ss, err := ParseLink("ss://YWVzLTI1Ni1nY206c2VjcmV0@ss.example.com:8388#SS%20Node")
	if err != nil || ss.Protocol != model.ProtocolShadowsocks || ss.Extra != "aes-256-gcm" || ss.Credential != "secret" || ss.Name != "SS Node" {
		t.Fatalf("ss: %+v, %v", ss, err)
	}
	so, err := ParseLink("socks://user:pass@127.0.0.1:1080#Local")
	if err != nil || so.Protocol != model.ProtocolSOCKS || so.Credential != "user" || so.Extra != "pass" {
		t.Fatalf("socks: %+v, %v", so, err)
	}
	hy, err := ParseLink("hy2://my-secret@hy.example.com:8443?sni=hy.example.com&insecure=1&obfs=salamander&obfs-password=obfs-pass#Hysteria%20Test")
	if err != nil || hy.Protocol != model.ProtocolHysteria2 || hy.Credential != "my-secret" || !hy.AllowInsecure || hy.ObfsPassword != "obfs-pass" {
		t.Fatalf("hy2: %+v, %v", hy, err)
	}
	if _, err := ParseLink("hy2://hy.example.com:443"); err == nil {
		t.Fatal("hy2 without password must fail")
	}
	if _, err := ParseLink("hy2://pass@hy.example.com:443?obfs=magic&obfs-password=x"); err == nil {
		t.Fatal("hy2 unknown obfs must fail")
	}
	if _, err := ParseLink("vless://uuid@example.com"); err == nil {
		t.Fatal("vless without port must fail")
	}
	fr, err := ParseLink("freedom://#Прямой")
	if err != nil || fr.Protocol != model.ProtocolFreedom || fr.Endpoint() != "direct" || fr.Name != "Прямой" {
		t.Fatalf("freedom: %+v, %v", fr, err)
	}
	if _, err := ParseLink("unknown://example.com:443"); err == nil {
		t.Fatal("unknown scheme must fail")
	}
}

func TestDetectImport(t *testing.T) {
	c := DetectImport("```json\n{\"outbounds\":[]}\n```")
	if c == nil || len(c.Configs) != 1 || c.Configs[0].JSON != `{"outbounds":[]}` {
		t.Fatalf("fenced config: %+v", c)
	}
	c = DetectImport(`{"remarks":"Мой сервер","outbounds":[]}`)
	if c == nil || c.Configs[0].Name == nil || *c.Configs[0].Name != "Мой сервер" {
		t.Fatalf("remarks: %+v", c)
	}
	c = DetectImport(`[{"remarks":"US-1","outbounds":[]},{"remarks":"DE-2","outbounds":[]},{"outbounds":[]}]`)
	if c == nil || len(c.Configs) != 3 || *c.Configs[0].Name != "US-1" || *c.Configs[1].Name != "DE-2" || c.Configs[2].Name != nil {
		t.Fatalf("config array: %+v", c)
	}
	if c := DetectImport(`[1,2,3]`); c != nil {
		t.Fatalf("[1,2,3] should be nil: %+v", c)
	}
	if c := DetectImport(`{"name":"просто объект"}`); c != nil {
		t.Fatalf("plain object should be nil: %+v", c)
	}
	c = DetectImport(`{"name":"Мой","protocol":"VLESS","address":"1.2.3.4","port":443,"credential":"uuid-1"}`)
	if c == nil || len(c.Servers) != 1 || c.Servers[0].Name != "Мой" || c.Servers[0].Protocol != model.ProtocolVLESS {
		t.Fatalf("server object: %+v", c)
	}
	c = DetectImport(`[{"name":"US-1","protocol":"VLESS","address":"1.1.1.1","port":443,"credential":"u1"},{"name":"DE-2","protocol":"TROJAN","address":"2.2.2.2","port":8443,"credential":"p2"},{"name":"без порта","protocol":"VLESS","address":"3.3.3.3"}]`)
	if c == nil || len(c.Servers) != 2 || c.Servers[1].Protocol != model.ProtocolTrojan {
		t.Fatalf("server array: %+v", c)
	}
	body := "vless://uuid@example.com:443#a\ntrojan://pass@example.org:443#b"
	c = DetectImport(base64.StdEncoding.EncodeToString([]byte(body)))
	if c == nil || len(c.Servers) != 2 {
		t.Fatalf("base64 body: %+v", c)
	}
	if c := DetectImport("привет, как дела?"); c != nil {
		t.Fatalf("garbage: %+v", c)
	}
}

func TestParseXrayConfig(t *testing.T) {
	raw := `{
      "remarks": "Главный сервер",
      "log": { "loglevel": "warning" },
      "outbounds": [
        { "protocol": "freedom", "tag": "direct" },
        { "protocol": "vless", "settings": { "vnext": [ { "address": "example.com", "port": 443, "users": [ { "id": "uuid-1", "flow": "xtls-rprx-vision" } ] } ] }, "streamSettings": { "network": "tcp", "security": "reality", "realitySettings": { "serverName": "www.example.com", "publicKey": "pbk", "shortId": "01ab", "spiderX": "/", "fingerprint": "chrome" } } }
      ]
    }`
	s := ParseXrayConfig(raw, strPtr("Главный сервер"))
	if s == nil || s.Protocol != model.ProtocolVLESS || s.Address != "example.com" || s.Port != 443 ||
		s.Extra != "xtls-rprx-vision" || s.SNI != "www.example.com" || s.PublicKey != "pbk" || s.JSON != raw {
		t.Fatalf("config parse: %+v", s)
	}
	vm := `{"outbounds":[{"protocol":"vmess","settings":{"vnext":[{"address":"vm.example.net","port":8443,"users":[{"id":"uid-2","alterId":32}]}]},"streamSettings":{"network":"ws","security":"tls","wsSettings":{"path":"/ws-path","host":"cdn.example.net"},"tlsSettings":{"serverName":"sni.example.net","alpn":["h2","http/1.1"]}}}]}`
	s = ParseXrayConfig(vm, nil)
	if s == nil || s.Extra != "32" || s.ALPN != "h2, http/1.1" || s.Path != "/ws-path" || s.Host != "cdn.example.net" || s.Name != "vm.example.net:8443" {
		t.Fatalf("vmess config: %+v", s)
	}
	hy := `{"outbounds":[{"protocol":"hysteria","settings":{"version":2,"address":"hy.example.io","port":443},"streamSettings":{"network":"hysteria","security":"tls","hysteriaSettings":{"version":2,"auth":"hy-pass"},"tlsSettings":{"serverName":"hy.example.io","allowInsecure":true}}}]}`
	s = ParseXrayConfig(hy, strPtr("Hysteria"))
	if s == nil || s.Protocol != model.ProtocolHysteria2 || s.Credential != "hy-pass" || !s.AllowInsecure {
		t.Fatalf("hy config: %+v", s)
	}
	fr := `{ "outbounds": [ { "protocol": "freedom", "tag": "direct" } ] }`
	if s = ParseXrayConfig(fr, strPtr("Прямой")); s == nil || s.Protocol != model.ProtocolFreedom || s.JSON != fr {
		t.Fatalf("freedom config: %+v", s)
	}
	if ParseXrayConfig("не json", nil) != nil || ParseXrayConfig(`{ "log": {} }`, nil) != nil {
		t.Fatal("garbage config must return nil")
	}
}

func strPtr(s string) *string { return &s }

func TestHeadersAndURL(t *testing.T) {
	meta := ParseSubscriptionHeaders(map[string]string{"subscription-userinfo": "upload=100; download=200; total=1000; expire=1700000000"})
	if meta.UploadBytes == nil || *meta.UploadBytes != 100 || meta.UsedBytes() == nil || *meta.UsedBytes() != 300 ||
		meta.TotalBytes == nil || *meta.TotalBytes != 1000 || meta.ExpireAtMillis == nil || *meta.ExpireAtMillis != 1700000000000 {
		t.Fatalf("meta: %+v", meta)
	}
	meta = ParseSubscriptionHeaders(map[string]string{"PROFILE-UPDATE-INTERVAL": "24", "ANNOUNCE": "Простое описание"})
	if meta.UpdateIntervalHrs == nil || *meta.UpdateIntervalHrs != 24 || meta.Announce == nil || *meta.Announce != "Простое описание" {
		t.Fatalf("meta 2: %+v", meta)
	}
	if v, reason := ValidateSubscriptionURL("http://sub.example.com"); v != "" || reason != model.ReasonInsecureURL {
		t.Fatalf("http must be rejected: %q %q", v, reason)
	}
	if v, _ := ValidateSubscriptionURL("  https://sub.example.com/path?token=abc \n"); v != "https://sub.example.com/path?token=abc" {
		t.Fatalf("https: %q", v)
	}
	if _, reason := ValidateSubscriptionURL("sub.example.com"); reason != model.ReasonInvalidURL {
		t.Fatal("no scheme must be invalid")
	}
	if host := SubscriptionHost("https://sub.example.com/path?x=1"); host != "sub.example.com" {
		t.Fatalf("host: %q", host)
	}
}
