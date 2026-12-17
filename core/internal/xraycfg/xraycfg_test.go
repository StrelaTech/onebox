package xraycfg

import (
	"encoding/json"
	"strings"
	"testing"

	"onebox/core/internal/model"
)

func TestBuildVless(t *testing.T) {
	p := model.Server{ID: "1", Name: "test", Protocol: model.ProtocolVLESS, Address: "example.com", Port: 443, Credential: "uuid-1", Network: "ws", Security: "tls", SNI: "foo.com", Path: "/ws", Host: "foo.com"}
	var cfg map[string]any
	if err := json.Unmarshal([]byte(Build(p, true, model.DefaultNetworkOptions())), &cfg); err != nil {
		t.Fatal(err)
	}
	obs := cfg["outbounds"].([]any)
	if len(obs) != 3 {
		t.Fatalf("outbounds = %d", len(obs))
	}
	proxy := obs[0].(map[string]any)
	if proxy["tag"] != "proxy" || proxy["protocol"] != "vless" {
		t.Fatalf("proxy = %+v", proxy)
	}
	stream := proxy["streamSettings"].(map[string]any)
	if stream["network"] != "ws" || stream["security"] != "tls" {
		t.Fatalf("stream = %+v", stream)
	}
	ws := stream["wsSettings"].(map[string]any)
	if ws["path"] != "/ws" || ws["host"] != "foo.com" {
		t.Fatalf("ws = %+v", ws)
	}
	tls := stream["tlsSettings"].(map[string]any)
	if tls["serverName"] != "foo.com" {
		t.Fatalf("tls = %+v", tls)
	}
	routing := cfg["routing"].(map[string]any)
	rules := routing["rules"].([]any)
	foundPrivate, foundBlock := false, false
	for _, r := range rules {
		rule := r.(map[string]any)
		if rule["outboundTag"] == "direct" {
			for _, ip := range rule["ip"].([]any) {
				if ip == "192.168.0.0/16" {
					foundPrivate = true
				}
			}
		}
		if rule["outboundTag"] == "block" {
			foundBlock = true
		}
	}
	if !foundPrivate || !foundBlock {
		t.Fatalf("routing rules: %+v", rules)
	}
}

func TestBuildOptions(t *testing.T) {
	p := model.Server{ID: "1", Protocol: model.ProtocolVLESS, Address: "e.com", Port: 443, Credential: "u", Security: "tls"}
	net := model.DefaultNetworkOptions()
	net.IdleTimeoutSec = 120
	net.ExcludedRoutes = "8.8.8.8, 10.20.0.0/16\nbad-token\n2001:db8::/32"
	var cfg map[string]any
	_ = json.Unmarshal([]byte(Build(p, false, net)), &cfg)
	level := cfg["policy"].(map[string]any)["levels"].(map[string]any)["0"].(map[string]any)
	if level["connIdle"] != float64(120) {
		t.Fatalf("connIdle = %v", level["connIdle"])
	}
	rules := cfg["routing"].(map[string]any)["rules"].([]any)
	first := rules[0].(map[string]any)
	ips := first["ip"].([]any)
	if len(ips) != 3 || ips[2] != "2001:db8::/32" || ips[0] != "8.8.8.8/32" {
		t.Fatalf("excluded routes: %+v", ips)
	}
	for _, r := range rules {
		if r.(map[string]any)["outboundTag"] == "block" {
			t.Fatal("blockAds=false must not add block rule")
		}
	}
}

func TestBuildHysteria(t *testing.T) {
	p := model.Server{ID: "2", Protocol: model.ProtocolHysteria2, Address: "hy.example.com", Port: 8443, Credential: "hy-pass", SNI: "hy.example.com", ObfsPassword: "obfs-pass", AllowInsecure: true, Security: "tls", Network: "hysteria"}
	var cfg map[string]any
	_ = json.Unmarshal([]byte(Build(p, true, model.DefaultNetworkOptions())), &cfg)
	proxy := cfg["outbounds"].([]any)[0].(map[string]any)
	if proxy["protocol"] != "hysteria" {
		t.Fatalf("protocol = %v", proxy["protocol"])
	}
	stream := proxy["streamSettings"].(map[string]any)
	if stream["network"] != "hysteria" || stream["hysteriaSettings"].(map[string]any)["auth"] != "hy-pass" {
		t.Fatalf("stream = %+v", stream)
	}
	mask := stream["finalmask"].(map[string]any)["udp"].([]any)[0].(map[string]any)
	if mask["type"] != "salamander" || mask["settings"].(map[string]any)["password"] != "obfs-pass" {
		t.Fatalf("mask = %+v", mask)
	}
}

func TestSnapshotRoundTrip(t *testing.T) {
	raw := `{"log":{"loglevel":"warning"},"outbounds":[{"protocol":"vless"}],"routing":{"rules":[]}}`
	p := model.Server{Protocol: model.ProtocolVLESS, JSON: raw}
	if got := Build(p, true, model.DefaultNetworkOptions()); got != raw {
		t.Fatalf("snapshot changed: %s", got)
	}
}

func TestWithInbounds(t *testing.T) {
	out := WithInbounds(`{"outbounds":[{"protocol":"freedom"}]}`, []map[string]any{TunInbound("onebox0", 1500), SocksInbound()})
	if !strings.Contains(out, `"protocol": "tun"`) || !strings.Contains(out, `"port": 10808`) || !strings.Contains(out, `"dns"`) {
		t.Fatalf("with inbounds: %s", out)
	}
}
