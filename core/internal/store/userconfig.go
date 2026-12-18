package store

import (
	"os"
	"strings"
)

// UserConfig returns the saved user JSON config ("" if none).
func (s *Store) UserConfig() string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.userCfg
}

// SaveUserConfig stores the JSON config (empty string clears it).
func (s *Store) SaveUserConfig(raw string) {
	s.mu.Lock()
	s.userCfg = strings.TrimSpace(raw)
	data := []byte(s.userCfg)
	if s.userCfg == "" {
		_ = os.Remove(s.userConfigPath())
	} else {
		_ = atomicWrite(s.userConfigPath(), data)
	}
	s.mu.Unlock()
}
