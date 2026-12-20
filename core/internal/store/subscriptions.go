package store

import (
	"os"

	"onebox/core/internal/model"
)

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

// ReorderSubscriptions applies a new subscription order by id.
func (s *Store) ReorderSubscriptions(ids []string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	if len(ids) != len(s.subs) {
		return false
	}
	byID := make(map[string]model.Subscription, len(s.subs))
	for _, sub := range s.subs {
		byID[sub.ID] = sub
	}
	reordered := make([]model.Subscription, 0, len(ids))
	seen := make(map[string]bool, len(ids))
	for _, id := range ids {
		sub, ok := byID[id]
		if !ok || seen[id] {
			return false
		}
		seen[id] = true
		reordered = append(reordered, sub)
	}
	s.subs = reordered
	s.persistProfilesLocked()
	return true
}

// ClearSelection switches to JSON config mode.
func (s *Store) ClearSelection() {
	s.mu.Lock()
	v := ""
	s.selected = &v
	s.persistProfilesLocked()
	s.mu.Unlock()
}

// ClearAll removes subscriptions and selection.
func (s *Store) ClearAll() {
	s.mu.Lock()
	s.subs = nil
	s.selected = nil
	_ = os.Remove(s.profilesPath())
	s.mu.Unlock()
}
