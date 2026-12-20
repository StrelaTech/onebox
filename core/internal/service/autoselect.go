package service

import (
	"net"
	"net/url"
	"strings"
	"time"

	"onebox/core/internal/model"
)

// ── Server auto-selection ────────────────────────────────────────────────

// scheduleAutoSelect debounces automatic server selection after ping events.
func (s *Service) scheduleAutoSelect() {
	if !s.Store.Settings().AutoSelectServer {
		return
	}
	s.autoMu.Lock()
	if s.autoTimer != nil {
		s.autoTimer.Stop()
	}
	s.autoTimer = time.AfterFunc(1200*time.Millisecond, func() {
		s.AutoSelectBest()
	})
	s.autoMu.Unlock()
}

// AutoSelectBest selects the reachable server with the lowest latency among
// eligible subscriptions and servers. It returns true when the selection
// changed.
func (s *Service) AutoSelectBest() bool {
	st := s.Store.Settings()
	if !st.AutoSelectServer {
		return false
	}
	pings := s.Engine.Pings()
	for _, ps := range pings {
		if ps.State == model.PingInProgress {
			return false
		}
	}
	excludedSubs := map[string]bool{}
	for _, id := range st.ExcludedSubscriptions {
		excludedSubs[id] = true
	}
	excludedServers := map[string]bool{}
	for _, id := range st.ExcludedServers {
		excludedServers[id] = true
	}
	onlySubID := st.OnlySubscriptionID
	if onlySubID != "" {
		found := false
		for _, sub := range s.Store.Subscriptions() {
			if sub.ID == onlySubID {
				found = true
				break
			}
		}
		if !found {
			onlySubID = ""
		}
	}

	bestMillis := int64(0)
	bestSubID, bestServerID := "", ""
	currentSubID, currentServerID := "", ""
	if cur := s.Store.SelectedSubscription(); cur != nil {
		currentSubID = cur.ID
		if srv := cur.SelectedServer(); srv != nil {
			currentServerID = srv.ID
		}
	}
	for _, sub := range s.Store.Subscriptions() {
		if onlySubID != "" && sub.ID != onlySubID {
			continue
		}
		if excludedSubs[sub.ID] {
			continue
		}
		for _, srv := range sub.Servers {
			if excludedServers[srv.ID] {
				continue
			}
			ps, ok := pings[srv.ID]
			if !ok || ps.State != model.PingOK {
				continue
			}
			if bestServerID == "" || ps.Millis < bestMillis {
				bestMillis = ps.Millis
				bestSubID = sub.ID
				bestServerID = srv.ID
			}
		}
	}
	if bestServerID == "" {
		return false
	}
	if bestServerID == currentServerID && bestSubID == currentSubID {
		return false
	}
	if !s.Store.SelectServer(bestSubID, bestServerID) {
		return false
	}
	s.Log.I("autoselect: selected server %s (%d ms) in subscription %s", bestServerID, bestMillis, bestSubID)
	s.emitSubscriptions()
	return true
}

// ── Provider (subscription URL host) ping ────────────────────────────────

// ProviderPings returns a copy of the last provider ping states.
func (s *Service) ProviderPings() map[string]model.PingState {
	s.providerPingMu.Lock()
	defer s.providerPingMu.Unlock()
	out := make(map[string]model.PingState, len(s.providerPings))
	for k, v := range s.providerPings {
		out[k] = v
	}
	return out
}

func (s *Service) setProviderPing(id string, ps model.PingState) {
	s.providerPingMu.Lock()
	s.providerPings[id] = ps
	s.providerPingMu.Unlock()
	s.Emit("providerPing", map[string]any{"subscriptionId": id, "state": ps})
}

// PingProviders starts pinging the hosts of URL subscriptions. An empty subID
// pings every URL subscription.
func (s *Service) PingProviders(subID string) int {
	var subs []model.Subscription
	if subID == "" {
		subs = s.Store.Subscriptions()
	} else if sub := s.Store.FindByID(subID); sub != nil {
		subs = []model.Subscription{*sub}
	}
	count := 0
	for _, sub := range subs {
		raw := strings.TrimSpace(sub.URL)
		if raw == "" {
			continue
		}
		parsed, err := url.Parse(raw)
		if err != nil || parsed.Hostname() == "" {
			continue
		}
		port := parsed.Port()
		if port == "" {
			if strings.EqualFold(parsed.Scheme, "http") {
				port = "80"
			} else {
				port = "443"
			}
		}
		id := sub.ID
		s.setProviderPing(id, model.PingState{State: model.PingInProgress})
		go s.pingProviderOnce(id, net.JoinHostPort(parsed.Hostname(), port))
		count++
	}
	return count
}

func (s *Service) pingProviderOnce(subID, addr string) {
	timeout := time.Duration(s.Store.Settings().PingTimeoutMs) * time.Millisecond
	if timeout < 500*time.Millisecond {
		timeout = 5 * time.Second
	}
	start := time.Now()
	conn, err := net.DialTimeout("tcp", addr, timeout)
	elapsed := time.Since(start).Milliseconds()
	if conn != nil {
		_ = conn.Close()
	}
	if err != nil {
		s.setProviderPing(subID, model.PingState{State: model.PingFailed, Reason: err.Error()})
		return
	}
	s.setProviderPing(subID, model.PingState{State: model.PingOK, Millis: elapsed})
}
