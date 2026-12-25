package engine

import (
	"testing"

	"onebox/core/internal/model"
)

func TestResolveGeoProvider(t *testing.T) {
	provider, urls, marker, err := resolveGeoProvider(
		model.GeoIPV2Fly,
		nil,
		geoIPSources,
		model.GeoIPV2Fly,
	)
	if err != nil || provider != model.GeoIPV2Fly || marker != model.GeoIPV2Fly || len(urls) == 0 {
		t.Fatalf("builtin resolve = %q %q %v", provider, marker, err)
	}
	provider, _, marker, err = resolveGeoProvider(
		"custom-s",
		[]model.GeoIPSource{{ID: "custom-s", URL: "https://example.com/geosite.dat"}},
		geoSiteSources,
		model.GeoSiteLoyalsoldier,
	)
	if err != nil || provider != "custom-s" || marker != "url:https://example.com/geosite.dat" {
		t.Fatalf("custom resolve = %q %q %v", provider, marker, err)
	}
	provider, _, _, err = resolveGeoProvider(
		"gone",
		nil,
		geoSiteSources,
		model.GeoSiteLoyalsoldier,
	)
	if err != nil || provider != model.GeoSiteLoyalsoldier {
		t.Fatalf("fallback resolve = %q %v", provider, err)
	}
	if _, _, _, err = resolveGeoProvider(
		"bad",
		[]model.GeoIPSource{{ID: "bad", URL: "ftp://example.com/file"}},
		geoIPSources,
		model.GeoIPV2Fly,
	); err == nil {
		t.Fatal("invalid custom URL must fail")
	}
}
