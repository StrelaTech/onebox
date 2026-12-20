package model

import (
	"strings"
)

// Subscription is a group of servers (URL subscription or manual collection).
type Subscription struct {
	ID                string   `json:"id"`
	Title             string   `json:"title"`
	Description       string   `json:"description"`
	UsedBytes         *int64   `json:"usedBytes"`
	TrafficLimit      *int64   `json:"trafficLimitBytes"`
	ExpireAtMillis    *int64   `json:"expireAtMillis"`
	Servers           []Server `json:"servers"`
	SelectedServerID  string   `json:"selectedServerId"`
	JSON              string   `json:"json,omitempty"`
	URL               string   `json:"url,omitempty"`
	SupportURL        string   `json:"supportUrl,omitempty"`
	WebPageURL        string   `json:"webPageUrl,omitempty"`
	UpdateIntervalHrs *int     `json:"updateIntervalHrs,omitempty"`
	LastUpdateMillis  int64    `json:"lastUpdateMillis"`
}

const ServersID = "local"

func (s Subscription) IsJSON() bool { return strings.TrimSpace(s.JSON) != "" }

// SelectedServer returns the active server (falling back to the first one).
func (s Subscription) SelectedServer() *Server {
	for i := range s.Servers {
		if s.Servers[i].ID == s.SelectedServerID {
			return &s.Servers[i]
		}
	}
	if len(s.Servers) > 0 {
		return &s.Servers[0]
	}
	return nil
}

// SubscriptionMeta is metadata parsed from subscription HTTP headers.
type SubscriptionMeta struct {
	Title             *string
	Announce          *string
	UploadBytes       *int64
	DownloadBytes     *int64
	TotalBytes        *int64
	ExpireAtMillis    *int64
	UpdateIntervalHrs *int
	SupportURL        *string
	WebPageURL        *string
}

func (m SubscriptionMeta) UsedBytes() *int64 {
	if m.UploadBytes == nil && m.DownloadBytes == nil {
		return nil
	}
	var total int64
	if m.UploadBytes != nil {
		total += *m.UploadBytes
	}
	if m.DownloadBytes != nil {
		total += *m.DownloadBytes
	}
	return &total
}
