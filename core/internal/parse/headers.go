package parse

import (
	"strconv"
	"strings"

	"onebox/core/internal/model"
)

// ParseSubscriptionHeaders parses Profile-Title, Announce,
// Subscription-Userinfo and Profile-Update-Interval.
func ParseSubscriptionHeaders(headers map[string]string) model.SubscriptionMeta {
	lower := map[string]string{}
	for k, v := range headers {
		lower[strings.ToLower(k)] = strings.TrimSpace(v)
	}
	meta := model.SubscriptionMeta{}
	if v, ok := lower["profile-title"]; ok {
		meta.Title = DecodeName(v)
	}
	if v, ok := lower["announce"]; ok {
		meta.Announce = DecodeName(v)
	}
	userinfo := lower["subscription-userinfo"]
	if userinfo != "" {
		fields := map[string]int64{}
		for _, part := range strings.FieldsFunc(userinfo, func(r rune) bool {
			return r == ';' || r == ',' || r == ' '
		}) {
			kv := strings.SplitN(strings.TrimSpace(part), "=", 2)
			if len(kv) != 2 {
				continue
			}
			key := strings.ToLower(strings.TrimSpace(kv[0]))
			if _, exists := fields[key]; exists {
				continue
			}
			if n, err := strconv.ParseInt(strings.TrimSpace(kv[1]), 10, 64); err == nil {
				fields[key] = n
			}
		}
		if v, ok := fields["upload"]; ok {
			meta.UploadBytes = &v
		}
		if v, ok := fields["download"]; ok {
			meta.DownloadBytes = &v
		}
		if v, ok := fields["total"]; ok && v > 0 {
			meta.TotalBytes = &v
		}
		if v, ok := fields["expire"]; ok {
			ms := v * 1000
			meta.ExpireAtMillis = &ms
		}
	}
	if v, ok := lower["profile-update-interval"]; ok {
		if n, err := strconv.Atoi(v); err == nil && n >= 1 && n <= 24*30 {
			meta.UpdateIntervalHrs = &n
		}
	}
	if v, ok := lower["support-url"]; ok && v != "" {
		meta.SupportURL = &v
	}
	if v, ok := lower["profile-web-page-url"]; ok && v != "" {
		meta.WebPageURL = &v
	}
	return meta
}
