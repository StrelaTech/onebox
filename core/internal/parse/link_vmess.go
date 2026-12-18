package parse

import (
	"encoding/json"
	"errors"
	"strconv"
	"strings"

	"onebox/core/internal/model"
)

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
