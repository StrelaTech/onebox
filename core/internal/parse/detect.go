package parse

import (
	"encoding/json"
	"strings"

	"onebox/core/internal/model"
)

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
