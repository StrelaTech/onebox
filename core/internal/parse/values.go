package parse

import (
	"encoding/json"
	"strconv"
	"strings"

	"onebox/core/internal/model"
)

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
