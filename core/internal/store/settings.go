package store

import (
	"onebox/core/internal/model"
)

// Settings returns a copy of the settings.
func (s *Store) Settings() model.Settings {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.settings
}

// UpdateSettings replaces settings after normalization.
func (s *Store) UpdateSettings(st model.Settings) model.Settings {
	st = st.Normalize()
	s.mu.Lock()
	s.settings = st
	s.persistSettingsLocked()
	s.mu.Unlock()
	return st
}

// ResetSettings restores defaults.
func (s *Store) ResetSettings() model.Settings {
	return s.UpdateSettings(model.DefaultSettings())
}
