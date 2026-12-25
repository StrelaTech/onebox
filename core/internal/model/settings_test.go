package model

import "testing"

func TestDefaultHappModeEnabled(t *testing.T) {
	if got := DefaultSettings(); !got.HappMode {
		t.Fatal("HappMode must be enabled by default")
	}
}

func TestGeoIPSettingsNormalize(t *testing.T) {
	st := DefaultSettings().Normalize()
	if st.GeoIPProvider != GeoIPV2Fly {
		t.Fatalf("default provider = %q, want %q", st.GeoIPProvider, GeoIPV2Fly)
	}
	st = Settings{
		GeoIPProvider: "custom-1",
		GeoIPCustom: []GeoIPSource{
			{ID: "custom-1", Name: "My GeoIP", URL: "https://example.com/geoip.dat"},
			{ID: "custom-1", Name: "Dup", URL: "https://example.com/other.dat"},
			{URL: ""},
		},
	}.Normalize()
	if st.GeoIPProvider != "custom-1" {
		t.Fatalf("custom provider = %q", st.GeoIPProvider)
	}
	if len(st.GeoIPCustom) != 2 {
		t.Fatalf("custom sources = %d, want 2", len(st.GeoIPCustom))
	}
	if st.GeoIPCustom[1].ID == "custom-1" || st.GeoIPCustom[1].ID == "" {
		t.Fatalf("duplicate id was not regenerated: %q", st.GeoIPCustom[1].ID)
	}
	st = Settings{GeoIPProvider: "missing"}.Normalize()
	if st.GeoIPProvider != GeoIPV2Fly {
		t.Fatalf("missing custom provider = %q, want fallback", st.GeoIPProvider)
	}
}
