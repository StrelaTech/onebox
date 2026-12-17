package service

import (
	"encoding/json"
	"strconv"
	"strings"

	"onebox/core/internal/model"
	"onebox/core/internal/parse"
)

func trimSpace(s string) string { return strings.TrimSpace(s) }
func itoa(n int) string         { return strconv.Itoa(n) }

func equalFoldASCII(a, b string) bool { return strings.EqualFold(a, b) }

func asString(v any) string {
	if s, ok := v.(string); ok {
		return s
	}
	return ""
}

func intVal(v any) int {
	switch t := v.(type) {
	case float64:
		return int(t)
	case int:
		return t
	case json.Number:
		n, _ := t.Int64()
		return int(n)
	}
	return 0
}

func boolVal(v any) bool {
	b, _ := v.(bool)
	return b
}

// ServerEditableJSON returns the JSON shown in the server editor/export.
func ServerEditableJSON(s model.Server) string {
	if strings.TrimSpace(s.JSON) != "" {
		var cfg map[string]any
		if json.Unmarshal([]byte(s.JSON), &cfg) == nil && cfg != nil {
			if s.Name != "" {
				if _, ok := cfg["remarks"]; !ok {
					if _, ok2 := cfg["name"]; !ok2 {
						cfg["remarks"] = s.Name
					}
				}
			}
			if b, err := json.MarshalIndent(cfg, "", "  "); err == nil {
				return string(b)
			}
		}
	}
	b, _ := json.MarshalIndent(flatServerObject(s), "", "  ")
	return string(b)
}

func flatServerObject(s model.Server) map[string]any {
	return map[string]any{
		"name": s.Name, "protocol": string(s.Protocol), "address": s.Address, "port": s.Port,
		"credential": s.Credential, "extra": s.Extra, "network": s.Network,
		"security": s.Security, "sni": s.SNI, "alpn": s.ALPN,
		"fingerprint": s.Fingerprint, "publicKey": s.PublicKey,
		"shortId": s.ShortID, "spiderX": s.SpiderX, "path": s.Path,
		"host": s.Host, "serviceName": s.ServiceName, "obfsPassword": s.ObfsPassword,
		"allowInsecure": s.AllowInsecure, "rawUrl": s.RawURL, "flag": s.Flag,
	}
}

// ServerExportObject is the object used in JSON export.
func ServerExportObject(s model.Server) any {
	if strings.TrimSpace(s.JSON) != "" {
		var cfg map[string]any
		if json.Unmarshal([]byte(s.JSON), &cfg) == nil && cfg != nil {
			if s.Name != "" {
				if _, ok := cfg["remarks"]; !ok {
					if _, ok2 := cfg["name"]; !ok2 {
						cfg["remarks"] = s.Name
					}
				}
			}
			return cfg
		}
	}
	return flatServerObject(s)
}

func looksLikeXrayConfig(obj map[string]any) bool {
	for _, k := range []string{"outbounds", "inbounds", "log", "dns", "routing"} {
		if _, ok := obj[k]; ok {
			return true
		}
	}
	return false
}

// ParseEditedServerJSON parses edited JSON preserving original id/name/rawUrl rules.
func ParseEditedServerJSON(text string, original model.Server) *model.Server {
	trimmed := strings.TrimSpace(text)
	var obj map[string]any
	if json.Unmarshal([]byte(trimmed), &obj) != nil || obj == nil {
		return nil
	}
	var parsed *model.Server
	if looksLikeXrayConfig(obj) {
		name := original.Name
		raw := asString(obj["remarks"])
		if raw == "" {
			raw = asString(obj["name"])
		}
		if d := parse.DecodeName(raw); d != nil && strings.TrimSpace(*d) != "" {
			name = *d
		}
		parsed = parse.ParseXrayConfig(trimmed, &name)
	} else {
		parsed = parse.ParseServerJSON(obj)
	}
	if parsed == nil {
		return nil
	}
	changed := parsed.Protocol != original.Protocol ||
		parsed.Address != original.Address ||
		parsed.Port != original.Port ||
		parsed.Credential != original.Credential ||
		parsed.Extra != original.Extra ||
		parsed.Network != original.Network ||
		parsed.Security != original.Security ||
		parsed.SNI != original.SNI ||
		parsed.ALPN != original.ALPN ||
		parsed.Fingerprint != original.Fingerprint ||
		parsed.PublicKey != original.PublicKey ||
		parsed.ShortID != original.ShortID ||
		parsed.SpiderX != original.SpiderX ||
		parsed.ObfsPassword != original.ObfsPassword ||
		parsed.AllowInsecure != original.AllowInsecure ||
		parsed.Path != original.Path ||
		parsed.Host != original.Host ||
		parsed.ServiceName != original.ServiceName
	parsed.ID = original.ID
	if strings.TrimSpace(parsed.Name) == "" {
		parsed.Name = original.Name
	}
	if changed {
		parsed.RawURL = ""
	} else if strings.TrimSpace(parsed.RawURL) == "" {
		parsed.RawURL = original.RawURL
	}
	if strings.TrimSpace(parsed.Flag) == "" {
		parsed.Flag = original.Flag
	}
	res := parsed.WithExtractedFlag()
	return &res
}
