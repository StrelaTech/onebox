package engine

import (
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"
)

type geoSource struct {
	url string
	tag string
}

// EnsureGeo downloads geoip.dat/geosite.dat lazily and points xray at the directory.
func (e *Engine) EnsureGeo() {
	dir := e.geoDir
	_ = os.MkdirAll(dir, 0o755)
	sources := map[string][]geoSource{
		"geoip.dat": {
			{"https://fastly.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/geoip.dat", "loyalsoldier"},
			{"https://github.com/Loyalsoldier/v2ray-rules-dat/raw/release/geoip.dat", "loyalsoldier"},
			{"https://raw.githubusercontent.com/Loyalsoldier/v2ray-rules-dat/release/geoip.dat", "loyalsoldier"},
			{"https://fastly.jsdelivr.net/gh/v2fly/geoip@release/geoip.dat", "v2fly"},
			{"https://github.com/v2fly/geoip/raw/release/geoip.dat", "v2fly"},
			{"https://raw.githubusercontent.com/v2fly/geoip/release/geoip.dat", "v2fly"},
		},
		"geosite.dat": {
			{"https://fastly.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/geosite.dat", "loyalsoldier"},
			{"https://github.com/Loyalsoldier/v2ray-rules-dat/raw/release/geosite.dat", "loyalsoldier"},
			{"https://raw.githubusercontent.com/Loyalsoldier/v2ray-rules-dat/release/geosite.dat", "loyalsoldier"},
			{"https://github.com/v2fly/domain-list-community/releases/latest/download/dlc.dat", "dlc"},
		},
	}
	for name, urls := range sources {
		target := filepath.Join(dir, name)
		marker := target + ".src"
		// Older builds downloaded geoip.dat from v2fly, which lacks some codes
		// used by provider configs (notably geoip:telegram). Prefer the extended
		// Loyalsoldier dataset and refresh legacy files once.
		expectedTag := urls[0].tag
		if st, err := os.Stat(target); err == nil && st.Size() > 0 {
			if current, err := os.ReadFile(marker); err == nil &&
				strings.TrimSpace(string(current)) == expectedTag {
				continue
			}
		}
		ok := false
		for _, src := range urls {
			if downloadFile(src.url, target, 1024) {
				_ = os.WriteFile(marker, []byte(src.tag), 0o644)
				e.log.I("GeoAssets: %s downloaded from %s", name, src.url)
				ok = true
				break
			}
		}
		if !ok {
			e.log.W("GeoAssets: %s could not be downloaded", name)
		}
	}
	_ = os.MkdirAll(dir, 0o755)
}

func downloadFile(rawURL, target string, minBytes int64) bool {
	part := target + ".part"
	defer os.Remove(part)
	client := &http.Client{Timeout: 90 * time.Second}
	req, err := http.NewRequest(http.MethodGet, rawURL, nil)
	if err != nil {
		return false
	}
	req.Header.Set("User-Agent", "OneBox/geo-assets")
	resp, err := client.Do(req)
	if err != nil || resp.StatusCode < 200 || resp.StatusCode >= 300 {
		if resp != nil {
			resp.Body.Close()
		}
		return false
	}
	defer resp.Body.Close()
	f, err := os.Create(part)
	if err != nil {
		return false
	}
	_, cpErr := io.Copy(f, resp.Body)
	closeErr := f.Close()
	if cpErr != nil || closeErr != nil {
		return false
	}
	if st, err := os.Stat(part); err != nil || st.Size() < minBytes {
		return false
	}
	_ = os.Remove(target)
	return os.Rename(part, target) == nil
}
