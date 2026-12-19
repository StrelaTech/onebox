// Package store persists application settings, subscriptions and user config as JSON files.
package store

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"sync"

	"onebox/core/internal/model"
)

type profilesFile struct {
	Subscriptions []model.Subscription `json:"subscriptions"`
	Selected      *string              `json:"selected"`
}

// Store holds all persistent app data.
type Store struct {
	mu       sync.RWMutex
	dir      string
	settings model.Settings
	subs     []model.Subscription
	selected *string
	userCfg  string
}

// Open loads data from dir (creating it if needed).
func Open(dir string) (*Store, error) {
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return nil, err
	}
	s := &Store{dir: dir, settings: model.DefaultSettings()}
	if err := s.load(); err != nil {
		return nil, err
	}
	return s, nil
}

func (s *Store) Dir() string { return s.dir }

func (s *Store) settingsPath() string   { return filepath.Join(s.dir, "settings.json") }
func (s *Store) profilesPath() string   { return filepath.Join(s.dir, "profiles.json") }
func (s *Store) userConfigPath() string { return filepath.Join(s.dir, "user_config.json") }

func (s *Store) load() error {
	if b, err := os.ReadFile(s.settingsPath()); err == nil && len(b) > 0 {
		st := model.DefaultSettings()
		if json.Unmarshal(b, &st) == nil {
			s.settings = st.Normalize()
		}
	}
	if b, err := os.ReadFile(s.profilesPath()); err == nil && len(b) > 0 {
		var pf profilesFile
		if json.Unmarshal(b, &pf) == nil {
			s.subs = normalizeSubs(pf.Subscriptions)
			s.selected = resolveSelected(pf.Selected, s.subs)
		}
	} else {
		s.selected = nil
	}
	if b, err := os.ReadFile(s.userConfigPath()); err == nil {
		s.userCfg = string(b)
	}
	return nil
}

func normalizeSubs(in []model.Subscription) []model.Subscription {
	out := make([]model.Subscription, 0, len(in))
	for _, sub := range in {
		if len(sub.Servers) == 0 {
			continue
		}
		if sub.ID == "" {
			sub.ID = model.NewID()
		}
		for i := range sub.Servers {
			if sub.Servers[i].ID == "" {
				sub.Servers[i].ID = model.NewID()
			}
			sub.Servers[i] = sub.Servers[i].WithExtractedFlag()
		}
		found := false
		for _, srv := range sub.Servers {
			if srv.ID == sub.SelectedServerID {
				found = true
				break
			}
		}
		if !found {
			sub.SelectedServerID = sub.Servers[0].ID
		}
		out = append(out, sub)
	}
	return out
}

func resolveSelected(selected *string, subs []model.Subscription) *string {
	if selected == nil {
		if len(subs) > 0 {
			id := subs[0].ID
			return &id
		}
		return nil
	}
	if *selected == "" {
		return selected // explicit JSON-config mode
	}
	for _, s := range subs {
		if s.ID == *selected {
			v := *selected
			return &v
		}
	}
	if len(subs) > 0 {
		id := subs[0].ID
		return &id
	}
	return nil
}

func (s *Store) persistSettingsLocked() {
	b, _ := json.MarshalIndent(s.settings, "", "  ")
	_ = atomicWrite(s.settingsPath(), b)
}

func (s *Store) persistProfilesLocked() {
	pf := profilesFile{Subscriptions: s.subs, Selected: s.selected}
	if pf.Subscriptions == nil {
		pf.Subscriptions = []model.Subscription{}
	}
	b, _ := json.MarshalIndent(pf, "", "  ")
	_ = atomicWrite(s.profilesPath(), b)
}

func atomicWrite(path string, data []byte) error {
	tmp := path + ".tmp"
	if err := os.WriteFile(tmp, data, 0o600); err != nil {
		return err
	}
	return os.Rename(tmp, path)
}

// ErrNotFound is returned for missing entities.
var ErrNotFound = errors.New("not found")
