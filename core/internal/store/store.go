// Package store persists application settings, subscriptions and user config as JSON files.
package store

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"strings"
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
		var st model.Settings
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

// Subscriptions returns a copy of all subscriptions.
func (s *Store) Subscriptions() []model.Subscription {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]model.Subscription, len(s.subs))
	copy(out, s.subs)
	return out
}

// SelectedSubscriptionID returns pointer: nil means "no explicit selection".
func (s *Store) SelectedSubscriptionID() *string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	if s.selected == nil {
		return nil
	}
	v := *s.selected
	return &v
}

// SelectedSubscription returns the active subscription or nil.
func (s *Store) SelectedSubscription() *model.Subscription {
	s.mu.RLock()
	defer s.mu.RUnlock()
	if s.selected != nil && *s.selected != "" {
		for i := range s.subs {
			if s.subs[i].ID == *s.selected {
				c := s.subs[i]
				return &c
			}
		}
	}
	if s.selected == nil && len(s.subs) > 0 {
		c := s.subs[0]
		return &c
	}
	return nil
}

// ActiveServer returns the selected server of the active subscription if any.
func (s *Store) ActiveServer() *model.Server {
	sub := s.SelectedSubscription()
	if sub == nil {
		return nil
	}
	return sub.SelectedServer()
}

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

// FindByURL finds a subscription by source URL.
func (s *Store) FindByURL(url string) *model.Subscription {
	s.mu.RLock()
	defer s.mu.RUnlock()
	for i := range s.subs {
		if s.subs[i].URL == url {
			c := s.subs[i]
			return &c
		}
	}
	return nil
}

// FindByID returns a copy of subscription by id.
func (s *Store) FindByID(id string) *model.Subscription {
	s.mu.RLock()
	defer s.mu.RUnlock()
	for i := range s.subs {
		if s.subs[i].ID == id {
			c := s.subs[i]
			return &c
		}
	}
	return nil
}

// MergeServersIntoStandardProfile adds servers to the local "Servers" profile.
func (s *Store) MergeServersIntoStandardProfile(servers []model.Server, defaultTitle string) (*model.Subscription, int) {
	if len(servers) == 0 {
		return nil, 0
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	idx := -1
	var existing *model.Subscription
	for i := range s.subs {
		if s.subs[i].ID == model.ServersID {
			c := s.subs[i]
			existing = &c
			idx = i
			break
		}
	}
	var base []model.Server
	if existing != nil {
		base = existing.Servers
	}
	prevCount := len(base)
	merged := model.DistinctServers(append(append([]model.Server{}, base...), servers...))
	added := len(merged) - prevCount
	if added <= 0 {
		return nil, 0
	}
	title := defaultTitle
	if existing != nil && strings.TrimSpace(existing.Title) != "" {
		title = existing.Title
	}
	selectedID := merged[0].ID
	if existing != nil {
		for _, srv := range merged {
			if srv.ID == existing.SelectedServerID {
				selectedID = srv.ID
				break
			}
		}
	}
	sub := model.Subscription{
		ID:               model.ServersID,
		Title:            title,
		Servers:          merged,
		SelectedServerID: selectedID,
	}
	if existing != nil {
		sub.JSON = existing.JSON
		sub.URL = existing.URL
		sub.Description = existing.Description
		sub.UsedBytes = existing.UsedBytes
		sub.TrafficLimit = existing.TrafficLimit
		sub.ExpireAtMillis = existing.ExpireAtMillis
		sub.LastUpdateMillis = existing.LastUpdateMillis
	}
	if idx >= 0 {
		s.subs[idx] = sub
	} else {
		s.subs = append(s.subs, sub)
	}
	id := sub.ID
	s.selected = &id
	s.persistProfilesLocked()
	c := sub
	return &c, added
}

// UpsertSubscription creates or replaces a subscription, preserving selected server.
func (s *Store) UpsertSubscription(in model.Subscription) model.Subscription {
	s.mu.Lock()
	defer s.mu.Unlock()
	in.Servers = model.DistinctServers(in.Servers)
	for i := range in.Servers {
		if in.Servers[i].ID == "" {
			in.Servers[i].ID = model.NewID()
		}
		in.Servers[i] = in.Servers[i].WithExtractedFlag()
	}
	idx := -1
	var existing *model.Subscription
	for i := range s.subs {
		if s.subs[i].ID == in.ID {
			c := s.subs[i]
			existing = &c
			idx = i
			break
		}
	}
	if existing != nil {
		var oldRaw, oldJSON string
		if sel := existing.SelectedServer(); sel != nil {
			oldRaw = sel.RawURL
			oldJSON = sel.JSON
		}
		found := ""
		for _, srv := range in.Servers {
			if oldRaw != "" && srv.RawURL == oldRaw {
				found = srv.ID
				break
			}
		}
		if found == "" && oldJSON != "" {
			for _, srv := range in.Servers {
				if srv.JSON == oldJSON {
					found = srv.ID
					break
				}
			}
		}
		if found == "" && len(in.Servers) > 0 {
			found = in.Servers[0].ID
		}
		in.SelectedServerID = found
	} else if in.SelectedServerID == "" || !hasServer(in.Servers, in.SelectedServerID) {
		if len(in.Servers) > 0 {
			in.SelectedServerID = in.Servers[0].ID
		}
	}
	if idx >= 0 {
		s.subs[idx] = in
	} else {
		s.subs = append(s.subs, in)
	}
	s.persistProfilesLocked()
	return in
}

func hasServer(list []model.Server, id string) bool {
	for _, s := range list {
		if s.ID == id {
			return true
		}
	}
	return false
}

// RemoveSubscription deletes a subscription.
func (s *Store) RemoveSubscription(id string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	found := false
	out := make([]model.Subscription, 0, len(s.subs))
	for _, sub := range s.subs {
		if sub.ID == id {
			found = true
			continue
		}
		out = append(out, sub)
	}
	if !found {
		return false
	}
	s.subs = out
	if s.selected != nil && *s.selected == id {
		if len(s.subs) > 0 {
			v := s.subs[0].ID
			s.selected = &v
		} else {
			s.selected = nil
		}
	}
	s.persistProfilesLocked()
	return true
}

// SelectSubscription selects an existing subscription.
func (s *Store) SelectSubscription(id string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, sub := range s.subs {
		if sub.ID == id {
			v := id
			s.selected = &v
			s.persistProfilesLocked()
			return true
		}
	}
	return false
}

// ClearSelection switches to JSON config mode.
func (s *Store) ClearSelection() {
	s.mu.Lock()
	v := ""
	s.selected = &v
	s.persistProfilesLocked()
	s.mu.Unlock()
}

// SelectServer chooses a server inside a subscription.
func (s *Store) SelectServer(subscriptionID, serverID string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	for i := range s.subs {
		if s.subs[i].ID != subscriptionID {
			continue
		}
		if !hasServer(s.subs[i].Servers, serverID) {
			return false
		}
		s.subs[i].SelectedServerID = serverID
		v := subscriptionID
		s.selected = &v
		s.persistProfilesLocked()
		return true
	}
	return false
}

// RemoveServer deletes a server from a subscription; removes empty subscription.
func (s *Store) RemoveServer(subscriptionID, serverID string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	found := false
	out := make([]model.Subscription, 0, len(s.subs))
	for _, sub := range s.subs {
		if sub.ID != subscriptionID {
			out = append(out, sub)
			continue
		}
		servers := make([]model.Server, 0, len(sub.Servers))
		for _, srv := range sub.Servers {
			if srv.ID == serverID {
				found = true
				continue
			}
			servers = append(servers, srv)
		}
		if len(servers) == 0 {
			continue
		}
		if !hasServer(servers, sub.SelectedServerID) {
			sub.SelectedServerID = servers[0].ID
		}
		sub.Servers = servers
		out = append(out, sub)
	}
	if !found {
		return false
	}
	s.subs = out
	if s.selected != nil && *s.selected != "" && !s.hasSubLocked(*s.selected) {
		if len(s.subs) > 0 {
			v := s.subs[0].ID
			s.selected = &v
		} else {
			s.selected = nil
		}
	}
	s.persistProfilesLocked()
	return true
}

func (s *Store) hasSubLocked(id string) bool {
	for _, sub := range s.subs {
		if sub.ID == id {
			return true
		}
	}
	return false
}

// UpdateServer replaces a server inside a subscription.
func (s *Store) UpdateServer(subscriptionID string, srv model.Server) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	for i := range s.subs {
		if s.subs[i].ID != subscriptionID {
			continue
		}
		for j := range s.subs[i].Servers {
			if s.subs[i].Servers[j].ID == srv.ID {
				s.subs[i].Servers[j] = srv
				s.persistProfilesLocked()
				return true
			}
		}
	}
	return false
}

// ClearAll removes subscriptions and selection.
func (s *Store) ClearAll() {
	s.mu.Lock()
	s.subs = nil
	s.selected = nil
	_ = os.Remove(s.profilesPath())
	s.mu.Unlock()
}

// ErrNotFound is returned for missing entities.
var ErrNotFound = errors.New("not found")
