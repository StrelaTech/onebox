package service

import (
	"context"
	"strings"
	"time"

	"onebox/core/internal/model"
)

// StartScheduler runs periodic subscription updates in the background.
func (s *Service) StartScheduler(ctx context.Context) {
	go func() {
		ticker := time.NewTicker(time.Minute)
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				s.runScheduledUpdate()
			}
		}
	}()
}

func (s *Service) runScheduledUpdate() {
	minutes := model.IntervalMinutes(s.Store.Settings().UpdateInterval)
	if minutes <= 0 {
		return
	}
	interval := time.Duration(minutes) * time.Minute
	now := time.Now().UnixMilli()
	for _, sub := range s.Store.Subscriptions() {
		if strings.TrimSpace(sub.URL) == "" {
			continue
		}
		last := sub.LastUpdateMillis
		if last == 0 {
			for _, srv := range sub.Servers {
				_ = srv
				break
			}
		}
		if last == 0 || now-last >= interval.Milliseconds() {
			s.Log.I("scheduler: auto-refreshing subscription %q", sub.Title)
			s.RefreshSubscription(sub.ID)
		}
	}
}
