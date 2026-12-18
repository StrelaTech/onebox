package store

import (
	"strings"

	"onebox/core/internal/model"
)

// ActiveServer returns the selected server of the active subscription if any.
func (s *Store) ActiveServer() *model.Server {
	sub := s.SelectedSubscription()
	if sub == nil {
		return nil
	}
	return sub.SelectedServer()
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
