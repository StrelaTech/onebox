package parse

import (
	"errors"
	"fmt"
	"net/url"
	"strings"

	"onebox/core/internal/model"
)

func parseVless(raw string) (model.Server, error) {
	u, err := url.Parse(raw)
	if err != nil || u.User == nil {
		return model.Server{}, errors.New("vless: нет UUID")
	}
	host := u.Hostname()
	port := parsePort(u)
	if host == "" {
		return model.Server{}, errors.New("vless: нет адреса")
	}
	if port <= 0 {
		return model.Server{}, errors.New("vless: нет порта")
	}
	q := queryMap(u)
	s := newServer(model.ProtocolVLESS)
	s.Name = fragmentName(u, host, port)
	s.Address, s.Port = host, port
	s.Credential = u.User.Username()
	s.Extra = q["flow"]
	s.Network = valueOr(q["type"], "tcp")
	s.Security = valueOr(q["security"], "none")
	s.SNI = q["sni"]
	s.ALPN = q["alpn"]
	s.Fingerprint = q["fp"]
	s.PublicKey = q["pbk"]
	s.ShortID = q["sid"]
	s.SpiderX = q["spx"]
	s.Path = q["path"]
	s.Host = q["host"]
	s.ServiceName = q["serviceName"]
	s.RawURL = raw
	return s, nil
}

func parseTrojan(raw string) (model.Server, error) {
	u, err := url.Parse(raw)
	if err != nil || u.User == nil {
		return model.Server{}, errors.New("trojan: нет пароля")
	}
	host := u.Hostname()
	port := parsePort(u)
	if host == "" {
		return model.Server{}, errors.New("trojan: нет адреса")
	}
	if port <= 0 {
		return model.Server{}, errors.New("trojan: нет порта")
	}
	q := queryMap(u)
	s := newServer(model.ProtocolTrojan)
	s.Name = fragmentName(u, host, port)
	s.Address, s.Port = host, port
	s.Credential = u.User.Username()
	s.Network = valueOr(q["type"], "tcp")
	s.Security = valueOr(q["security"], "tls")
	s.SNI = q["sni"]
	s.ALPN = q["alpn"]
	s.Fingerprint = q["fp"]
	s.Path = q["path"]
	s.Host = q["host"]
	s.ServiceName = q["serviceName"]
	s.RawURL = raw
	return s, nil
}

func parseSocks(raw string) (model.Server, error) {
	u, err := url.Parse(raw)
	if err != nil {
		return model.Server{}, errors.New("socks: нет адреса")
	}
	host := u.Hostname()
	port := parsePort(u)
	if host == "" {
		return model.Server{}, errors.New("socks: нет адреса")
	}
	if port <= 0 {
		return model.Server{}, errors.New("socks: нет порта")
	}
	cred, extra := "", ""
	if u.User != nil {
		cred = u.User.Username()
		extra, _ = u.User.Password()
	}
	s := newServer(model.ProtocolSOCKS)
	s.Name = fragmentName(u, host, port)
	s.Address, s.Port = host, port
	s.Credential, s.Extra = cred, extra
	s.RawURL = raw
	return s, nil
}

func parseHysteria2(raw string) (model.Server, error) {
	u, err := url.Parse(raw)
	if err != nil || u.User == nil {
		return model.Server{}, errors.New("hysteria2: нет пароля")
	}
	host := u.Hostname()
	port := parsePort(u)
	if host == "" {
		return model.Server{}, errors.New("hysteria2: нет адреса")
	}
	if port <= 0 {
		return model.Server{}, errors.New("hysteria2: нет порта")
	}
	q := queryMap(u)
	obfs := q["obfs-password"]
	if obfs != "" && !strings.EqualFold(q["obfs"], "salamander") {
		return model.Server{}, fmt.Errorf("hysteria2: неизвестная обфускация: %s", q["obfs"])
	}
	cred := u.User.Username()
	if pass, ok := u.User.Password(); ok && pass != "" {
		cred += ":" + pass
	}
	s := newServer(model.ProtocolHysteria2)
	s.Name = fragmentName(u, host, port)
	s.Address, s.Port = host, port
	s.Credential = cred
	s.SNI = q["sni"]
	s.ObfsPassword = obfs
	s.AllowInsecure = q["insecure"] == "1" || strings.EqualFold(q["insecure"], "true")
	s.Network = "hysteria"
	s.Security = "tls"
	s.RawURL = raw
	return s, nil
}

func parseFreedom(raw string) (model.Server, error) {
	fragment := ""
	if i := strings.IndexByte(raw, '#'); i >= 0 {
		fragment = raw[i+1:]
	}
	name := "Freedom"
	if decoded := DecodeName(fragment); decoded != nil && *decoded != "" {
		name = *decoded
	}
	s := newServer(model.ProtocolFreedom)
	s.Name = name
	s.Address = "direct"
	s.Port = 0
	s.RawURL = raw
	return s, nil
}
