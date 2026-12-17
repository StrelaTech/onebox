package parse

import (
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"net/url"
	"strconv"
	"strings"

	"onebox/core/internal/model"
)

func newServer(protocol model.Protocol) model.Server {
	return model.Server{ID: model.NewID(), Protocol: protocol, Network: "tcp", Security: "none"}
}

func queryMap(u *url.URL) map[string]string {
	out := map[string]string{}
	for k, v := range u.Query() {
		if len(v) > 0 {
			out[k] = v[0]
		} else {
			out[k] = ""
		}
	}
	return out
}

func fragmentName(u *url.URL, host string, port int) string {
	if name := DecodeName(u.Fragment); name != nil && *name != "" {
		return *name
	}
	return fmt.Sprintf("%s:%d", host, port)
}

// ParseLink parses one proxy share link.
func ParseLink(raw string) (model.Server, error) {
	u := strings.TrimSpace(raw)
	if u == "" {
		return model.Server{}, errors.New("пустая ссылка")
	}
	idx := strings.Index(u, "://")
	if idx <= 0 {
		return model.Server{}, errors.New("нет схемы (://)")
	}
	scheme := strings.ToLower(u[:idx])
	normalized := scheme + u[idx:]
	var srv model.Server
	var err error
	switch scheme {
	case "vless":
		srv, err = parseVless(normalized)
	case "vmess":
		srv, err = parseVmess(normalized)
	case "trojan":
		srv, err = parseTrojan(normalized)
	case "ss":
		srv, err = parseShadowsocks(normalized)
	case "socks", "socks5":
		srv, err = parseSocks(normalized)
	case "hy2", "hysteria2":
		srv, err = parseHysteria2(normalized)
	case "freedom", "direct":
		srv, err = parseFreedom(normalized)
	default:
		return model.Server{}, fmt.Errorf("неизвестная схема: %s", scheme)
	}
	if err != nil {
		return model.Server{}, err
	}
	return srv.WithExtractedFlag(), nil
}

// ParseMany parses non-empty link lines, skipping malformed entries.
func ParseMany(text string) []model.Server {
	out := []model.Server{}
	for _, line := range strings.Split(text, "\n") {
		line = strings.TrimSpace(line)
		if line == "" || !strings.Contains(line, "://") {
			continue
		}
		if s, err := ParseLink(line); err == nil {
			out = append(out, s)
		}
	}
	return out
}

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

func parseVmess(raw string) (model.Server, error) {
	body := strings.TrimPrefix(raw, "vmess://")
	payload := body
	if i := strings.IndexByte(payload, '#'); i >= 0 {
		payload = payload[:i]
	}
	payload = strings.TrimSpace(payload)
	if i := strings.IndexByte(payload, '?'); i >= 0 {
		payload = payload[:i]
	}
	bytes, ok := decodeBase64Raw(payload)
	if !ok {
		return model.Server{}, errors.New("vmess: не удалось декодировать base64")
	}
	var obj map[string]any
	if err := json.Unmarshal(bytes, &obj); err != nil {
		return model.Server{}, errors.New("vmess: некорректный JSON")
	}
	getStr := func(key, def string) string {
		v, ok := obj[key]
		if !ok || v == nil {
			return def
		}
		switch t := v.(type) {
		case string:
			if t == "" {
				return def
			}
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
			return def
		}
	}
	host := getStr("add", "")
	if host == "" {
		return model.Server{}, errors.New("vmess: нет адреса")
	}
	port, err := strconv.Atoi(getStr("port", ""))
	if err != nil || port <= 0 {
		return model.Server{}, errors.New("vmess: нет порта")
	}
	id := getStr("id", "")
	if id == "" {
		return model.Server{}, errors.New("vmess: нет UUID")
	}
	netw := getStr("net", "tcp")
	tls := getStr("tls", "none")
	wsHost := getStr("host", "")
	sni := getStr("sni", "")
	if sni == "" {
		sni = wsHost
	}
	name := host + ":" + strconv.Itoa(port)
	if ps := getStr("ps", ""); ps != "" {
		if decoded := DecodeName(ps); decoded != nil && *decoded != "" {
			name = *decoded
		}
	}
	if tls != "tls" {
		tls = "none"
	}
	s := newServer(model.ProtocolVMess)
	s.Name = name
	s.Address, s.Port = host, port
	s.Credential = id
	s.Extra = getStr("aid", "0")
	s.Network = netw
	s.Security = tls
	s.SNI = sni
	s.ALPN = getStr("alpn", "")
	s.Fingerprint = getStr("fp", "")
	s.Path = getStr("path", "")
	s.Host = wsHost
	if netw == "grpc" {
		s.ServiceName = getStr("path", "")
	}
	s.RawURL = raw
	return s, nil
}

func parseShadowsocks(raw string) (model.Server, error) {
	body := strings.TrimPrefix(raw, "ss://")
	withoutFragment := body
	fragment := ""
	if i := strings.IndexByte(body, '#'); i >= 0 {
		withoutFragment = body[:i]
		fragment = body[i+1:]
	}
	main := withoutFragment
	if i := strings.IndexByte(main, '?'); i >= 0 {
		main = main[:i]
	}
	var method, password, host string
	var port int
	if at := strings.LastIndexByte(main, '@'); at >= 0 {
		userInfo := main[:at]
		hostPort := main[at+1:]
		decodedUser := userInfo
		if !strings.Contains(userInfo, ":") {
			bytes, ok := decodeBase64Raw(userInfo)
			if !ok {
				return model.Server{}, errors.New("ss: не удалось декодировать userinfo")
			}
			decodedUser = string(bytes)
		}
		sep := strings.IndexByte(decodedUser, ':')
		if sep < 0 {
			return model.Server{}, errors.New("ss: нет метода шифрования")
		}
		method, password = decodedUser[:sep], decodedUser[sep+1:]
		var err error
		host, port, err = parseHostPort(hostPort)
		if err != nil {
			return model.Server{}, err
		}
	} else {
		bytes, ok := decodeBase64Raw(main)
		if !ok {
			return model.Server{}, errors.New("ss: некорректный формат")
		}
		decoded := string(bytes)
		at := strings.LastIndexByte(decoded, '@')
		if at < 0 {
			return model.Server{}, errors.New("ss: нет разделителя @")
		}
		creds := decoded[:at]
		sep := strings.IndexByte(creds, ':')
		if sep < 0 {
			return model.Server{}, errors.New("ss: нет метода шифрования")
		}
		method, password = creds[:sep], creds[sep+1:]
		var err error
		host, port, err = parseHostPort(decoded[at+1:])
		if err != nil {
			return model.Server{}, err
		}
	}
	name := host + ":" + strconv.Itoa(port)
	if decoded := DecodeName(fragment); decoded != nil && *decoded != "" {
		name = *decoded
	}
	s := newServer(model.ProtocolShadowsocks)
	s.Name = name
	s.Address, s.Port = host, port
	s.Credential = password
	s.Extra = method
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

func parsePort(u *url.URL) int {
	if p, err := strconv.Atoi(u.Port()); err == nil {
		return p
	}
	return 0
}

func parseHostPort(value string) (string, int, error) {
	v := strings.TrimSuffix(strings.TrimSpace(value), "/")
	if strings.HasPrefix(v, "[") {
		end := strings.IndexByte(v, ']')
		if end < 0 {
			return "", 0, errors.New("некорректный IPv6 адрес")
		}
		host := v[1:end]
		port, err := strconv.Atoi(strings.TrimPrefix(v[end+1:], ":"))
		if err != nil {
			return "", 0, errors.New("нет порта")
		}
		return host, port, nil
	}
	sep := strings.LastIndexByte(v, ':')
	if sep < 0 {
		return "", 0, errors.New("нет порта")
	}
	port, err := strconv.Atoi(v[sep+1:])
	if err != nil {
		return "", 0, errors.New("некорректный порт")
	}
	return v[:sep], port, nil
}

func valueOr(v, def string) string {
	if v == "" {
		return def
	}
	return v
}

// ValidateSubscriptionURL validates and normalizes a subscription URL. Only
// https:// is accepted; plaintext http:// returns a specific reason.
func ValidateSubscriptionURL(raw string) (string, string) {
	text := strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(strings.TrimPrefix(raw, "\uFEFF")), ""))
	if text == "" {
		return "", model.ReasonInvalidURL
	}
	idx := strings.Index(text, "://")
	if idx < 0 {
		return "", model.ReasonInvalidURL
	}
	scheme := strings.ToLower(text[:idx])
	switch scheme {
	case "http":
		return "", model.ReasonInsecureURL
	case "https":
	default:
		return "", model.ReasonInvalidURL
	}
	u, err := url.Parse(text)
	if err != nil || u.Hostname() == "" {
		return "", model.ReasonInvalidURL
	}
	return text, ""
}

// SubscriptionHost extracts the host from a subscription URL, if any.
func SubscriptionHost(raw string) string {
	u, err := url.Parse(strings.TrimSpace(raw))
	if err != nil {
		return ""
	}
	return u.Hostname()
}

// IsIPLiteral reports whether s is an IPv4 or IPv6 literal (not a hostname).
func IsIPLiteral(s string) bool {
	if net.ParseIP(s) != nil {
		return true
	}
	return false
}
