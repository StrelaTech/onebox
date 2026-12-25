package service

import (
	"crypto/rand"
	"errors"
	"fmt"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"time"
)

const (
	// AppVersion is the OneBox application version reported to subscription servers.
	AppVersion = "26.1.8"
	// HappVersion is the version mimicked when Happ compatibility mode is enabled.
	HappVersion = "3.26.1"

	subscriptionTimeout   = 45 * time.Second
	maxSubscriptionBytes  = 32 * 1024 * 1024
	maxSubscriptionRedirs = 5
)

// newSubscriptionHTTPClient creates an HTTP client with strict timeouts and a
// redirect policy that never downgrades to plaintext HTTP or leaks Referer.
func newSubscriptionHTTPClient() *http.Client {
	transport := http.DefaultTransport.(*http.Transport).Clone()
	transport.Proxy = http.ProxyFromEnvironment
	transport.DialContext = (&net.Dialer{
		Timeout:   15 * time.Second,
		KeepAlive: 30 * time.Second,
	}).DialContext
	transport.TLSHandshakeTimeout = 10 * time.Second
	transport.ResponseHeaderTimeout = 20 * time.Second
	transport.ExpectContinueTimeout = time.Second
	transport.IdleConnTimeout = 60 * time.Second
	transport.ForceAttemptHTTP2 = true

	return &http.Client{
		Timeout:   subscriptionTimeout,
		Transport: transport,
		CheckRedirect: func(req *http.Request, via []*http.Request) error {
			if len(via) >= maxSubscriptionRedirs {
				return fmt.Errorf("too many redirects (max %d)", maxSubscriptionRedirs)
			}
			if !strings.EqualFold(req.URL.Scheme, "https") {
				return errors.New("redirect to non-https URL rejected")
			}
			req.Header.Del("Referer")
			return nil
		},
	}
}

// subscriptionHeaders returns all headers sent when fetching subscriptions.
// In Happ compatibility mode the User-Agent and X-App-Version are replaced
// with Happ ones while the device headers stay the same.
func (s *Service) subscriptionHeaders() map[string]string {
	st := s.Store.Settings()
	ua := strings.TrimSpace(st.SubscriptionUserAgent)
	appVersion := AppVersion
	if st.HappMode {
		ua = "Happ/" + HappVersion
		appVersion = HappVersion
	} else if ua == "" {
		ua = "OneBox/" + AppVersion
	}

	headers := map[string]string{
		"User-Agent":          ua,
		"Accept":              "*/*",
		"X-Device-Model":      deviceModel(),
		"X-Device-OS":         deviceOS(),
		"X-Device-OS-Version": deviceOSVersion(),
		"X-App-Version":       appVersion,
		"X-Platform":          runtime.GOOS,
	}
	// HWID can be disabled, but is mandatory while masquerading as Happ.
	if st.HappMode || st.SendHwid {
		headers["X-HWID"] = s.hwid()
	}
	return headers
}

// hwid returns a stable per-installation identifier stored next to app data.
func (s *Service) hwid() string {
	s.hwidOnce.Do(func() {
		path := filepath.Join(s.Store.Dir(), "hwid")
		if b, err := os.ReadFile(path); err == nil {
			if v := strings.TrimSpace(string(b)); v != "" {
				s.hwidValue = v
				return
			}
		}
		v := newUUID()
		if err := os.WriteFile(path, []byte(v+"\n"), 0o600); err != nil {
			s.Log.W("subscription: failed to persist hwid: %v", err)
		}
		s.hwidValue = v
	})
	return s.hwidValue
}

func newUUID() string {
	b := make([]byte, 16)
	if _, err := rand.Read(b); err != nil {
		// crypto/rand failure is practically impossible; fall back to time.
		now := time.Now().UnixNano()
		for i := range b {
			b[i] = byte(now >> (i * 3))
		}
	}
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	return fmt.Sprintf("%x-%x-%x-%x-%x", b[0:4], b[4:6], b[6:8], b[8:10], b[10:16])
}

func deviceOS() string {
	switch runtime.GOOS {
	case "android":
		return "Android"
	case "linux":
		return "Linux"
	case "windows":
		return "Windows"
	case "darwin":
		return "macOS"
	case "ios":
		return "iOS"
	default:
		return runtime.GOOS
	}
}

func deviceModel() string {
	if v := strings.TrimSpace(os.Getenv("ONEBOX_DEVICE_MODEL")); v != "" {
		return v
	}
	switch runtime.GOOS {
	case "android":
		if v := strings.TrimSpace(os.Getenv("ANDROID_MODEL")); v != "" {
			return v
		}
		if v := androidBuildProp("ro.product.model"); v != "" {
			return v
		}
	case "linux":
		if v := readTrimmedFile("/sys/devices/virtual/dmi/id/product_name"); v != "" &&
			!strings.EqualFold(v, "System Product Name") &&
			!strings.EqualFold(v, "To be filled by O.E.M.") {
			return v
		}
	case "windows":
		if v := strings.TrimSpace(os.Getenv("COMPUTERNAME")); v != "" {
			return v
		}
	}
	if h, err := os.Hostname(); err == nil {
		if v := strings.TrimSpace(h); v != "" {
			return v
		}
	}
	return "OneBox"
}

func deviceOSVersion() string {
	if v := strings.TrimSpace(os.Getenv("ONEBOX_OS_VERSION")); v != "" {
		return v
	}
	switch runtime.GOOS {
	case "android":
		if v := androidBuildProp("ro.build.version.release"); v != "" {
			return v
		}
	case "linux":
		if v := readTrimmedFile("/proc/sys/kernel/osrelease"); v != "" {
			return v
		}
		if v := osReleaseField("VERSION_ID"); v != "" {
			return v
		}
	}
	return "unknown"
}

func readTrimmedFile(path string) string {
	b, err := os.ReadFile(path)
	if err != nil {
		return ""
	}
	return strings.TrimSpace(string(b))
}

func androidBuildProp(key string) string {
	b, err := os.ReadFile("/system/build.prop")
	if err != nil {
		return ""
	}
	for _, line := range strings.Split(string(b), "\n") {
		line = strings.TrimSpace(line)
		if strings.HasPrefix(line, "#") {
			continue
		}
		k, v, ok := strings.Cut(line, "=")
		if ok && strings.TrimSpace(k) == key {
			return strings.TrimSpace(v)
		}
	}
	return ""
}

func osReleaseField(key string) string {
	b, err := os.ReadFile("/etc/os-release")
	if err != nil {
		return ""
	}
	for _, line := range strings.Split(string(b), "\n") {
		k, v, ok := strings.Cut(strings.TrimSpace(line), "=")
		if ok && k == key {
			return strings.Trim(strings.TrimSpace(v), `"'`)
		}
	}
	return ""
}
