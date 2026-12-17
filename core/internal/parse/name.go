// Package parse implements share-link, JSON and subscription parsing.
package parse

import (
	"encoding/base64"
	"regexp"
	"strings"
)

var percentSeq = regexp.MustCompile(`%[0-9A-Fa-f]{2}`)

// DecodeName decodes a display name that may be URL-encoded, explicitly
// prefixed with "base64:", or a bare base64 string. It is conservative:
// undecodable text is returned as-is, and only an empty/garbage prefix yields nil.
func DecodeName(raw string) *string {
	value := strings.TrimSpace(strings.TrimPrefix(strings.TrimPrefix(raw, "\uFEFF"), ""))
	if value == "" {
		return nil
	}
	lower := strings.ToLower(value)
	if strings.HasPrefix(lower, "base64:") && strings.TrimSpace(value[len("base64:"):]) == "" {
		return nil
	}

	text := value
	for i := 0; i < 2; i++ {
		if out, ok := decodeWithPrefix(text); ok {
			return &out
		}
		if dec, ok := percentDecode(text); ok {
			text = dec
		}
	}
	if out, ok := decodeWithPrefix(text); ok {
		return &out
	}
	if out, ok := decodeBase64Heuristic(text); ok {
		return &out
	}
	return &text
}

func percentDecode(text string) (string, bool) {
	if !percentSeq.MatchString(text) {
		return "", false
	}
	out, err := pathUnescape(text)
	if err != nil || out == "" {
		return "", false
	}
	return out, true
}

// pathUnescape decodes %XX without treating '+' as a space.
func pathUnescape(s string) (string, error) {
	var b strings.Builder
	for i := 0; i < len(s); i++ {
		if s[i] == '%' && i+2 < len(s) {
			hi, ok1 := fromHex(s[i+1])
			lo, ok2 := fromHex(s[i+2])
			if ok1 && ok2 {
				b.WriteByte(hi<<4 | lo)
				i += 2
				continue
			}
		}
		b.WriteByte(s[i])
	}
	return b.String(), nil
}

func fromHex(c byte) (byte, bool) {
	switch {
	case c >= '0' && c <= '9':
		return c - '0', true
	case c >= 'a' && c <= 'f':
		return c - 'a' + 10, true
	case c >= 'A' && c <= 'F':
		return c - 'A' + 10, true
	}
	return 0, false
}

func decodeWithPrefix(text string) (string, bool) {
	if len(text) < 7 || !strings.EqualFold(text[:7], "base64:") {
		return "", false
	}
	payload := strings.TrimSpace(text[7:])
	if payload == "" {
		return "", false
	}
	if out, ok := decodeBase64Text(payload); ok {
		return out, true
	}
	if unquoted, ok := percentDecode(payload); ok && unquoted != payload {
		if out, ok := decodeBase64Text(unquoted); ok {
			return out, true
		}
		return unquoted, true
	}
	return payload, true
}

func toBase64Alphabet(text string) string {
	var b strings.Builder
	for _, r := range text {
		if r == ' ' || r == '\n' || r == '\r' || r == '\t' {
			continue
		}
		switch r {
		case '-':
			b.WriteRune('+')
		case '_':
			b.WriteRune('/')
		default:
			b.WriteRune(r)
		}
	}
	return b.String()
}

func isBase64Body(s string) bool {
	for _, r := range s {
		if !(r >= 'A' && r <= 'Z' || r >= 'a' && r <= 'z' || r >= '0' && r <= '9' || r == '+' || r == '/') {
			return false
		}
	}
	return len(s) > 0
}

func decodeBase64Raw(text string) ([]byte, bool) {
	compact := toBase64Alphabet(text)
	pad := (4 - len(compact)%4) % 4
	padded := compact + strings.Repeat("=", pad)
	for _, enc := range []*base64.Encoding{base64.StdEncoding, base64.RawStdEncoding} {
		if b, err := enc.DecodeString(padded); err == nil {
			return b, true
		}
	}
	if b, err := base64.StdEncoding.DecodeString(compact); err == nil {
		return b, true
	}
	return nil, false
}

func isPrintableText(text string) bool {
	if text == "" {
		return false
	}
	total, printable := 0, 0
	for _, r := range text {
		total++
		if r == '\n' || r == '\r' || r == '\t' || r == '\uFFFD' || r < 32 || r == 127 {
			if r == '\n' || r == '\r' || r == '\t' {
				printable++
			}
			continue
		}
		printable++
	}
	return total > 0 && float64(printable)/float64(total) >= 0.95
}

func decodeBase64Text(text string) (string, bool) {
	compact := toBase64Alphabet(text)
	body := strings.TrimRight(compact, "=")
	padding := len(compact) - len(body)
	if body == "" || padding > 2 || !isBase64Body(body) {
		return "", false
	}
	bytes, ok := decodeBase64Raw(text)
	if !ok || len(bytes) == 0 {
		return "", false
	}
	decoded := string(bytes)
	if strings.TrimSpace(decoded) == "" || !isPrintableText(decoded) {
		return "", false
	}
	return decoded, true
}

func decodeBase64Heuristic(text string) (string, bool) {
	compact := toBase64Alphabet(text)
	if len(compact) < 8 {
		return "", false
	}
	body := strings.TrimRight(compact, "=")
	padding := len(compact) - len(body)
	if body == "" || padding > 2 || !isBase64Body(body) {
		return "", false
	}
	out, ok := decodeBase64Text(text)
	if !ok || out == text {
		return "", false
	}
	return out, true
}

// DecodeBase64OrNull decodes a base64 subscription body, rejecting binary data.
func DecodeBase64OrNull(text string) *string {
	compact := strings.Map(func(r rune) rune {
		if r == ' ' || r == '\n' || r == '\r' || r == '\t' {
			return -1
		}
		return r
	}, text)
	if len(compact) < 8 {
		return nil
	}
	variants := []string{compact, strings.NewReplacer("-", "+", "_", "/").Replace(compact)}
	for _, variant := range variants {
		padded := variant + strings.Repeat("=", (4-len(variant)%4)%4)
		bytes, err := base64.StdEncoding.DecodeString(padded)
		if err != nil && variant != compact {
			bytes, err = base64.RawStdEncoding.DecodeString(strings.TrimRight(variant, "="))
		}
		if err != nil || len(bytes) == 0 {
			continue
		}
		decoded := string(bytes)
		if strings.TrimSpace(decoded) == "" || decoded == text {
			continue
		}
		good, total := 0, 0
		for _, r := range decoded {
			total++
			if r == '\n' || r == '\r' || r == '\t' || (r >= 32 && r <= 126) {
				good++
			}
		}
		if float64(good)/float64(total) < 0.95 {
			continue
		}
		return &decoded
	}
	return nil
}
