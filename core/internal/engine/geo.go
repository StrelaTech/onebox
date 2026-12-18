package engine

import (
	"io"
	"net/http"
	"os"
	"path/filepath"
	"time"
)

// EnsureGeo downloads geoip.dat/geosite.dat lazily and points xray at the directory.
func (e *Engine) EnsureGeo() {
	dir := e.geoDir
	_ = os.MkdirAll(dir, 0o755)
	sources := map[string][]string{
		"geoip.dat": {
			"https://fastly.jsdelivr.net/gh/v2fly/geoip@release/geoip.dat",
			"https://github.com/v2fly/geoip/raw/release/geoip.dat",
			"https://raw.githubusercontent.com/v2fly/geoip/release/geoip.dat",
			"https://fastly.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/geoip.dat",
		},
		"geosite.dat": {
			"https://fastly.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/geosite.dat",
			"https://github.com/v2fly/domain-list-community/releases/latest/download/dlc.dat",
			"https://github.com/Loyalsoldier/v2ray-rules-dat/raw/release/geosite.dat",
			"https://raw.githubusercontent.com/Loyalsoldier/v2ray-rules-dat/release/geosite.dat",
		},
	}
	for name, urls := range sources {
		target := filepath.Join(dir, name)
		if st, err := os.Stat(target); err == nil && st.Size() > 0 {
			continue
		}
		ok := false
		for _, u := range urls {
			if downloadFile(u, target, 1024) {
				e.log.I("GeoAssets: %s downloaded from %s", name, u)
				ok = true
				break
			}
		}
		if !ok {
			e.log.W("GeoAssets: %s could not be downloaded", name)
		}
	}
	_ = os.Setenv("xray.location.asset", dir)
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
