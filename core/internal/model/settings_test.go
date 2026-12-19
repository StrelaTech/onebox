package model

import "testing"

func TestDefaultHappModeEnabled(t *testing.T) {
	if got := DefaultSettings(); !got.HappMode {
		t.Fatal("HappMode must be enabled by default")
	}
}
