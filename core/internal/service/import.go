package service

import (
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"strings"
	"time"

	"onebox/core/internal/model"
	"onebox/core/internal/parse"
)

// ── Import / subscriptions ───────────────────────────────────────────────

func failure(reason string) model.ImportResult {
	return model.ImportResult{OK: false, Reason: reason}
}

// AddText imports arbitrary text: URL subscription, share links, JSON/base64.
func (s *Service) AddText(raw string) model.ImportResult {
	text := strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(raw), "\uFEFF"))
	if text == "" {
		return failure(model.ReasonEmptyContent)
	}
	return s.route(text, 0)
}

func (s *Service) route(text string, depth int) model.ImportResult {
	if url, reason := parse.ValidateSubscriptionURL(text); url != "" {
		s.Log.I("import: recognized subscription URL")
		return s.importURL(url)
	} else if reason == model.ReasonInsecureURL {
		s.Log.W("import: rejected insecure http:// subscription URL")
		return failure(model.ReasonInsecureURL)
	}

	if content := parse.DetectImport(text); content != nil {
		if len(content.Servers) > 0 {
			return s.mergeIntoStandard(content.Servers)
		}
		if len(content.Configs) > 0 {
			var servers []model.Server
			for _, cfg := range content.Configs {
				if srv := parse.ParseXrayConfig(cfg.JSON, cfg.Name); srv != nil {
					servers = append(servers, *srv)
				}
			}
			if len(servers) == 0 {
				return failure(model.ReasonUnrecognized)
			}
			return s.mergeIntoStandard(servers)
		}
	}

	if depth < 3 {
		if decoded := parse.DecodeBase64OrNull(text); decoded != nil {
			if url, _ := parse.ValidateSubscriptionURL(*decoded); url != "" {
				s.Log.I("import: base64-wrapped subscription URL")
				return s.importURL(url)
			}
		}
	}
	return failure(model.ReasonUnrecognized)
}

func (s *Service) mergeIntoStandard(servers []model.Server) model.ImportResult {
	distinct := model.DistinctServers(servers)
	if len(distinct) == 0 {
		return failure(model.ReasonUnrecognized)
	}
	sub, added := s.Store.MergeServersIntoStandardProfile(distinct, "Servers")
	if sub == nil || added <= 0 {
		return failure(model.ReasonNoNewServers)
	}
	s.Log.I("import: added %d servers to standard profile (total %d)", added, len(sub.Servers))
	s.emitSubscriptions()
	return model.ImportResult{
		OK: true, Subscription: sub, Created: false,
		ServersCount: len(sub.Servers), ServersAdded: added,
	}
}

type fetchResponse struct {
	headers map[string]string
	body    string
}

func (s *Service) fetchSubscription(rawURL string) (*fetchResponse, error) {
	req, err := http.NewRequest(http.MethodGet, rawURL, nil)
	if err != nil {
		return nil, err
	}
	for k, v := range s.subscriptionHeaders() {
		req.Header.Set(k, v)
	}
	resp, err := s.httpClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return nil, fmt.Errorf("HTTP %d", resp.StatusCode)
	}
	body, err := io.ReadAll(io.LimitReader(resp.Body, maxSubscriptionBytes+1))
	if err != nil {
		return nil, err
	}
	if len(body) > maxSubscriptionBytes {
		return nil, fmt.Errorf("response body exceeds %d bytes", maxSubscriptionBytes)
	}
	if strings.TrimSpace(string(body)) == "" {
		return nil, errors.New("empty response body")
	}
	headers := map[string]string{}
	for k, v := range resp.Header {
		headers[strings.ToLower(k)] = strings.Join(v, ", ")
	}
	return &fetchResponse{headers: headers, body: string(body)}, nil
}

func (s *Service) importURL(url string) model.ImportResult {
	resp, err := s.fetchSubscription(url)
	if err != nil {
		s.Log.E("import: failed to fetch subscription: %v", err)
		return failure(model.ReasonNetwork)
	}
	settings := s.Store.Settings()
	meta := parse.ParseSubscriptionHeaders(resp.headers)
	content := parse.DetectImport(resp.body)
	if content == nil {
		return failure(model.ReasonEmptyContent)
	}
	title := url
	ignored := func(key string) bool { return settings.IgnoresMetadata(key) }
	if !ignored(model.MetadataTitle) && meta.Title != nil && strings.TrimSpace(*meta.Title) != "" {
		title = strings.TrimSpace(*meta.Title)
	} else if host := parse.SubscriptionHost(url); host != "" {
		title = host
	}
	desc := ""
	if !ignored(model.MetadataDescription) && meta.Announce != nil {
		desc = *meta.Announce
	}
	existing := s.Store.FindByURL(url)

	var servers []model.Server
	switch {
	case len(content.Servers) > 0:
		servers = content.Servers
	case len(content.Configs) > 0:
		for _, cfg := range content.Configs {
			if srv := parse.ParseXrayConfig(cfg.JSON, cfg.Name); srv != nil {
				servers = append(servers, *srv)
			}
		}
	}
	if len(servers) == 0 {
		return failure(model.ReasonEmptyContent)
	}
	sub := model.Subscription{
		ID:               model.NewID(),
		Title:            title,
		Description:      desc,
		Servers:          servers,
		URL:              url,
		LastUpdateMillis: time.Now().UnixMilli(),
	}
	if !ignored(model.MetadataTraffic) {
		sub.UsedBytes = meta.UsedBytes()
		sub.TrafficLimit = meta.TotalBytes
	}
	if !ignored(model.MetadataExpiry) {
		sub.ExpireAtMillis = meta.ExpireAtMillis
	}
	if !ignored(model.MetadataUpdateInterval) {
		sub.UpdateIntervalHrs = meta.UpdateIntervalHrs
	}
	if !ignored(model.MetadataSupportURL) {
		if meta.SupportURL != nil {
			sub.SupportURL = strings.TrimSpace(*meta.SupportURL)
		}
	}
	if !ignored(model.MetadataWebPageURL) {
		if meta.WebPageURL != nil {
			sub.WebPageURL = strings.TrimSpace(*meta.WebPageURL)
		}
	}
	created := existing == nil
	if existing != nil {
		sub.ID = existing.ID
		sub.SelectedServerID = existing.SelectedServerID
		if existing.Title != "" && ignored(model.MetadataTitle) {
			// Keep the existing title when provider title updates are ignored.
			sub.Title = existing.Title
		}
		if ignored(model.MetadataDescription) {
			sub.Description = existing.Description
		}
		if ignored(model.MetadataTraffic) {
			sub.UsedBytes = existing.UsedBytes
			sub.TrafficLimit = existing.TrafficLimit
		}
		if ignored(model.MetadataExpiry) {
			sub.ExpireAtMillis = existing.ExpireAtMillis
		}
		if ignored(model.MetadataUpdateInterval) {
			sub.UpdateIntervalHrs = existing.UpdateIntervalHrs
		}
		if ignored(model.MetadataSupportURL) {
			sub.SupportURL = existing.SupportURL
		}
		if ignored(model.MetadataWebPageURL) {
			sub.WebPageURL = existing.WebPageURL
		}
	}
	saved := s.Store.UpsertSubscription(sub)
	s.Log.I("import: subscription %q %s, %d servers", saved.Title, map[bool]string{true: "created", false: "updated"}[created], len(saved.Servers))
	s.emitSubscriptions()
	return model.ImportResult{
		OK: true, Subscription: &saved, Created: created,
		ServersCount: len(saved.Servers), ServersAdded: len(saved.Servers),
	}
}

// RefreshSubscription refetches a URL subscription by id.
func (s *Service) RefreshSubscription(id string) model.ImportResult {
	sub := s.Store.FindByID(id)
	if sub == nil {
		return failure(model.ReasonInvalidURL)
	}
	if strings.TrimSpace(sub.URL) == "" {
		return failure(model.ReasonEmptyContent)
	}
	return s.importURL(sub.URL)
}

// ImportShared imports a QR share payload.
func (s *Service) ImportShared(payload string) SharedImportResult {
	entries := ShareDecode(payload)
	if entries == nil {
		return SharedImportResult{Recognized: false}
	}
	res := SharedImportResult{Recognized: true}
	for _, e := range entries {
		if e.URL != "" {
			r := s.AddText(e.URL)
			if r.OK {
				res.SubscriptionsAdded++
				res.ServersAdded += r.ServersCount
			} else {
				res.Failed++
				s.Log.W("share import: %s failed: %s", e.URL, r.Reason)
			}
			continue
		}
		if len(e.Servers) == 0 {
			res.Failed++
			continue
		}
		r := s.mergeIntoStandard(e.Servers)
		if r.OK {
			res.SubscriptionsAdded++
			res.ServersAdded += r.ServersAdded
		}
	}
	s.Log.I("share import: subs=%d servers=%d failed=%d", res.SubscriptionsAdded, res.ServersAdded, res.Failed)
	return res
}

// ShareEncode encodes all subscriptions into a QR payload.
func (s *Service) ShareEncode() string {
	return ShareEncode(s.Store.Subscriptions())
}

// ExportJSON exports all servers and subscription configs as one JSON array.
func (s *Service) ExportJSON() string {
	items := []any{}
	for _, sub := range s.Store.Subscriptions() {
		for _, srv := range sub.Servers {
			items = append(items, ServerExportObject(srv))
		}
		if strings.TrimSpace(sub.JSON) != "" {
			var cfg any
			if json.Unmarshal([]byte(sub.JSON), &cfg) == nil {
				items = append(items, cfg)
			}
		}
	}
	b, _ := json.MarshalIndent(items, "", "  ")
	return string(b)
}
