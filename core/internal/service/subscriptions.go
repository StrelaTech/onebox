package service

import (
	"errors"

	"onebox/core/internal/model"
	"onebox/core/internal/store"
)

// SelectSubscription chooses a subscription ("" clears selection -> JSON config).
func (s *Service) SelectSubscription(id string) bool {
	var ok bool
	if id == "" {
		s.Store.ClearSelection()
		ok = true
	} else {
		ok = s.Store.SelectSubscription(id)
	}
	if ok {
		s.emitSubscriptions()
	}
	return ok
}

// RemoveSubscription deletes a subscription.
func (s *Service) RemoveSubscription(id string) bool {
	ok := s.Store.RemoveSubscription(id)
	if ok {
		s.emitSubscriptions()
	}
	return ok
}

// ReorderSubscriptions applies a new subscription order.
func (s *Service) ReorderSubscriptions(ids []string) bool {
	ok := s.Store.ReorderSubscriptions(ids)
	if ok {
		s.emitSubscriptions()
	}
	return ok
}

// SelectServer selects a server and makes its subscription active.
func (s *Service) SelectServer(subID, serverID string) bool {
	ok := s.Store.SelectServer(subID, serverID)
	if ok {
		s.emitSubscriptions()
	}
	return ok
}

// RemoveServer removes a server from a subscription.
func (s *Service) RemoveServer(subID, serverID string) bool {
	ok := s.Store.RemoveServer(subID, serverID)
	if ok {
		s.emitSubscriptions()
	}
	return ok
}

// ServerEditableJSON returns editable JSON for one server.
func (s *Service) ServerEditableJSON(subID, serverID string) (string, error) {
	sub := s.Store.FindByID(subID)
	if sub == nil {
		return "", store.ErrNotFound
	}
	for _, srv := range sub.Servers {
		if srv.ID == serverID {
			return ServerEditableJSON(srv), nil
		}
	}
	return "", store.ErrNotFound
}

// UpdateServerJSON applies edited JSON and returns the resulting server.
func (s *Service) UpdateServerJSON(subID, serverID, text string) (*model.Server, error) {
	sub := s.Store.FindByID(subID)
	if sub == nil {
		return nil, store.ErrNotFound
	}
	var orig *model.Server
	for i := range sub.Servers {
		if sub.Servers[i].ID == serverID {
			orig = &sub.Servers[i]
			break
		}
	}
	if orig == nil {
		return nil, store.ErrNotFound
	}
	edited := ParseEditedServerJSON(text, *orig)
	if edited == nil {
		return nil, errors.New("invalid server JSON")
	}
	if !s.Store.UpdateServer(subID, *edited) {
		return nil, store.ErrNotFound
	}
	s.Log.I("server %s updated in subscription %s", serverID, subID)
	s.emitSubscriptions()
	return edited, nil
}

// PingServer starts pinging a server in the background. The server may live
// in any subscription when subID is empty or the id is not found there.
func (s *Service) PingServer(subID, serverID string) bool {
	var candidates []model.Subscription
	if subID != "" {
		if sub := s.Store.FindByID(subID); sub != nil {
			candidates = append(candidates, *sub)
		}
	} else if sub := s.Store.SelectedSubscription(); sub != nil {
		candidates = append(candidates, *sub)
	}
	for _, sub := range s.Store.Subscriptions() {
		if subID != "" && sub.ID == subID {
			continue
		}
		if len(candidates) > 0 && sub.ID == candidates[0].ID {
			continue
		}
		candidates = append(candidates, sub)
	}
	st := s.Store.Settings()
	for _, sub := range candidates {
		for _, srv := range sub.Servers {
			if srv.ID == serverID {
				s.Engine.PingAsync(srv, st)
				return true
			}
		}
	}
	return false
}

// PingAll starts pinging every server in a subscription. An empty subID pings
// every server across all subscriptions.
func (s *Service) PingAll(subID string) int {
	st := s.Store.Settings()
	if subID == "" {
		count := 0
		for _, sub := range s.Store.Subscriptions() {
			for _, srv := range sub.Servers {
				s.Engine.PingAsync(srv, st)
				count++
			}
		}
		return count
	}
	sub := s.Store.FindByID(subID)
	if sub == nil {
		return 0
	}
	for _, srv := range sub.Servers {
		s.Engine.PingAsync(srv, st)
	}
	return len(sub.Servers)
}
