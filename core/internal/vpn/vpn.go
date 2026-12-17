// Package vpn contains platform-specific TUN and Kill Switch helpers.
package vpn

import (
	"context"
	"net"
	"time"

	"onebox/core/internal/logx"
	"onebox/core/internal/model"
)

// Options describe one TUN session.
type Options struct {
	MTU            int
	ServerAddress  string
	ExcludedRoutes []string
	Mode           model.ConnectionMode
	TunName        string
}

// Platform is implemented per OS.
type Platform interface {
	// OpenTun prepares the TUN device. Returns fd >= 0 for xray.tun.fd,
	// or -1 when xray creates the interface itself (Windows).
	OpenTun(ctx context.Context, opts Options) (int, error)
	// AfterStart runs post-start configuration (Windows adapter routes/DNS).
	AfterStart(ctx context.Context, opts Options) error
	// Close tears down the TUN. keep=true keeps the device alive for Kill Switch (Android).
	Close(keep bool)
	// EnableKillSwitch blocks non-tunnel traffic.
	EnableKillSwitch(ctx context.Context, opts Options) error
	// DisableKillSwitch removes blocking rules.
	DisableKillSwitch(ctx context.Context) error
}

func waitCtx(ctx context.Context, d time.Duration) error {
	select {
	case <-ctx.Done():
		return ctx.Err()
	case <-time.After(d):
		return nil
	}
}

func isIPLiteral(v string) bool {
	ip := net.ParseIP(v)
	return ip != nil && (ip.To4() != nil || len(v) > 0)
}

var _ = logx.Entry{}
