package service

import (
	"net/http"
	"net/url"
	"strings"
	"testing"

	"onebox/core/internal/store"
)

func TestSubscriptionHeaders(t *testing.T) {
	dir := t.TempDir()
	st, err := store.Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	svc := &Service{Store: st}

	if !st.Settings().HappMode {
		t.Fatal("HappMode must be enabled by default")
	}
	settings := st.Settings()
	settings.HappMode = false
	st.UpdateSettings(settings)

	h := svc.subscriptionHeaders()
	if h["User-Agent"] != "OneBox/"+AppVersion {
		t.Fatalf("default UA = %q", h["User-Agent"])
	}
	if h["Accept"] != "*/*" {
		t.Fatalf("Accept = %q", h["Accept"])
	}
	for _, key := range []string{
		"User-Agent", "Accept", "X-HWID", "X-Device-Model",
		"X-Device-OS", "X-Device-OS-Version", "X-App-Version", "X-Platform",
	} {
		if strings.TrimSpace(h[key]) == "" {
			t.Fatalf("missing header %s", key)
		}
	}
	if h["X-App-Version"] != AppVersion {
		t.Fatalf("X-App-Version = %q", h["X-App-Version"])
	}
	hwid := h["X-HWID"]
	if h2 := svc.subscriptionHeaders(); h2["X-HWID"] != hwid {
		t.Fatalf("hwid is not stable: %q vs %q", hwid, h2["X-HWID"])
	}

	settings = st.Settings()
	settings.SubscriptionUserAgent = "Custom/1.0"
	st.UpdateSettings(settings)
	if got := svc.subscriptionHeaders()["User-Agent"]; got != "Custom/1.0" {
		t.Fatalf("custom UA = %q", got)
	}

	settings = st.Settings()
	settings.SubscriptionUserAgent = "Custom/1.0"
	settings.HappMode = true
	st.UpdateSettings(settings)
	h = svc.subscriptionHeaders()
	if h["User-Agent"] != "Happ/"+HappVersion {
		t.Fatalf("Happ UA = %q", h["User-Agent"])
	}
	if h["X-App-Version"] != HappVersion {
		t.Fatalf("Happ X-App-Version = %q", h["X-App-Version"])
	}
	if h["X-HWID"] != hwid {
		t.Fatalf("Happ HWID changed: %q vs %q", h["X-HWID"], hwid)
	}
}

func TestSubscriptionRedirectPolicy(t *testing.T) {
	client := newSubscriptionHTTPClient()
	httpsReq, _ := http.NewRequest(http.MethodGet, "https://sub.example.com/list", nil)
	httpsReq.Header.Set("Referer", "https://sub.example.com/token")
	if err := client.CheckRedirect(httpsReq, []*http.Request{httpsReq}); err != nil {
		t.Fatalf("https redirect rejected: %v", err)
	}
	if httpsReq.Header.Get("Referer") != "" {
		t.Fatalf("Referer leaked: %q", httpsReq.Header.Get("Referer"))
	}

	httpURL, _ := url.Parse("http://sub.example.com/list")
	httpReq, _ := http.NewRequest(http.MethodGet, httpURL.String(), nil)
	if err := client.CheckRedirect(httpReq, []*http.Request{httpsReq}); err == nil {
		t.Fatal("http redirect was allowed")
	}
}
