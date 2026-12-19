package store

import (
	"os"
	"path/filepath"
	"testing"
)

func TestLegacySettingsDefaultToHappMode(t *testing.T) {
	dir := t.TempDir()
	// Settings written before happMode existed had no such key.
	legacy := `{"language":"en","theme":"dark","blockAds":true}`
	if err := os.WriteFile(filepath.Join(dir, "settings.json"), []byte(legacy), 0o600); err != nil {
		t.Fatal(err)
	}
	st, err := Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	if !st.Settings().HappMode {
		t.Fatal("legacy settings should default happMode to true")
	}
	// An explicit false must still be respected.
	explicit := `{"language":"en","happMode":false}`
	if err := os.WriteFile(filepath.Join(dir, "settings.json"), []byte(explicit), 0o600); err != nil {
		t.Fatal(err)
	}
	st, err = Open(dir)
	if err != nil {
		t.Fatal(err)
	}
	if st.Settings().HappMode {
		t.Fatal("explicit happMode=false should be preserved")
	}
}
