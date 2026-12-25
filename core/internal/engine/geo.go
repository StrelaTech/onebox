package engine

import (
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"time"

	"onebox/core/internal/model"
)

var geoIPSources = map[string][]string{
	model.GeoIPV2Fly: {
		"https://fastly.jsdelivr.net/gh/v2fly/geoip@release/geoip.dat",
		"https://github.com/v2fly/geoip/raw/release/geoip.dat",
		"https://raw.githubusercontent.com/v2fly/geoip/release/geoip.dat",
	},
	model.GeoIPLoyalsoldier: {
		"https://fastly.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/geoip.dat",
		"https://github.com/Loyalsoldier/v2ray-rules-dat/raw/release/geoip.dat",
		"https://raw.githubusercontent.com/Loyalsoldier/v2ray-rules-dat/release/geoip.dat",
	},
}

var geositeURLs = []string{
	"https://fastly.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/geosite.dat",
	"https://github.com/v2fly/domain-list-community/releases/latest/download/dlc.dat",
	"https://github.com/Loyalsoldier/v2ray-rules-dat/raw/release/geosite.dat",
	"https://raw.githubusercontent.com/Loyalsoldier/v2ray-rules-dat/release/geosite.dat",
}

// EnsureGeo downloads the selected geoip.dat and geosite.dat when missing or
// when the selected GeoIP source changed. It points xray at the directory.
func (e *Engine) EnsureGeo(st model.Settings) {
	if err := e.ensureGeoIP(st, false); err != nil {
		e.log.W("GeoAssets: geoip.dat: %v", err)
	}
	if err := e.ensureGeoSite(); err != nil {
		e.log.W("GeoAssets: geosite.dat: %v", err)
	}
	_ = os.MkdirAll(e.geoDir, 0o755)
}

// RefreshGeoIP force-downloads the selected GeoIP dataset.
func (e *Engine) RefreshGeoIP(st model.Settings) error {
	if err := e.ensureGeoIP(st, true); err != nil {
		e.log.W("GeoAssets: geoip.dat refresh failed: %v", err)
		return err
	}
	return nil
}

func (e *Engine) ensureGeoIP(st model.Settings, force bool) error {
	e.geoMu.Lock()
	defer e.geoMu.Unlock()
	dir := e.geoDir
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	provider, urls, marker, err := resolveGeoIP(st)
	if err != nil {
		return err
	}
	target := filepath.Join(dir, "geoip.dat")
	markerPath := target + ".src"

	if !force {
		if info, statErr := os.Stat(target); statErr == nil && info.Size() > 0 {
			current, markerErr := os.ReadFile(markerPath)
			if markerErr == nil && strings.TrimSpace(string(current)) == marker {
				return nil
			}
			// Older builds downloaded geoip.dat without a source marker; treat it
			// as the historical v2fly dataset so existing installs keep working.
			if provider == model.GeoIPV2Fly && markerErr != nil {
				_ = os.WriteFile(markerPath, []byte(marker), 0o644)
				return nil
			}
		}
	}

	for _, rawURL := range urls {
		if downloadFile(rawURL, target, 1024) {
			_ = os.WriteFile(markerPath, []byte(marker), 0o644)
			e.log.I("GeoAssets: geoip.dat downloaded from %s (%s)", rawURL, provider)
			return nil
		}
	}
	return errors.New("could not download geoip.dat")
}

func resolveGeoIP(st model.Settings) (provider string, urls []string, marker string, err error) {
	provider = strings.TrimSpace(st.GeoIPProvider)
	if provider == "" {
		provider = model.GeoIPV2Fly
	}
	if builtin, ok := geoIPSources[provider]; ok {
		return provider, builtin, provider, nil
	}
	for _, src := range st.GeoIPCustom {
		if src.ID != provider {
			continue
		}
		raw := strings.TrimSpace(src.URL)
		parsed, parseErr := url.Parse(raw)
		if parseErr != nil || parsed.Host == "" || (parsed.Scheme != "http" && parsed.Scheme != "https") {
			return "", nil, "", fmt.Errorf("invalid custom GeoIP URL")
		}
		return provider, []string{raw}, "url:" + raw, nil
	}
	// The selected custom source is gone: fall back to the default dataset.
	return model.GeoIPV2Fly, geoIPSources[model.GeoIPV2Fly], model.GeoIPV2Fly, nil
}

func (e *Engine) ensureGeoSite() error {
	e.geoMu.Lock()
	defer e.geoMu.Unlock()
	dir := e.geoDir
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	target := filepath.Join(dir, "geosite.dat")
	markerPath := target + ".src"
	const marker = "default"
	if info, statErr := os.Stat(target); statErr == nil && info.Size() > 0 {
		current, markerErr := os.ReadFile(markerPath)
		if markerErr != nil {
			_ = os.WriteFile(markerPath, []byte(marker), 0o644)
			return nil
		}
		if strings.TrimSpace(string(current)) == marker {
			return nil
		}
	}
	for _, rawURL := range geositeURLs {
		if downloadFile(rawURL, target, 1024) {
			_ = os.WriteFile(markerPath, []byte(marker), 0o644)
			e.log.I("GeoAssets: geosite.dat downloaded from %s", rawURL)
			return nil
		}
	}
	return errors.New("could not download geosite.dat")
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
