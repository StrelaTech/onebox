//go:build !linux && !android && !windows

package vpn

import (
	"context"
	"errors"

	"onebox/core/internal/logx"
)

type unsupportedPlatform struct {
	log *logx.Logger
}

func New(log *logx.Logger, tunSocket string) Platform {
	return &unsupportedPlatform{log: log}
}

func (p *unsupportedPlatform) OpenTun(ctx context.Context, opts Options) (int, error) {
	return -1, errors.New("vpn is not supported on this platform")
}
func (p *unsupportedPlatform) AfterStart(ctx context.Context, opts Options) error { return nil }
func (p *unsupportedPlatform) Close(keep bool)                                    {}
func (p *unsupportedPlatform) EnableKillSwitch(ctx context.Context, opts Options) error {
	return errors.New("kill switch is not supported on this platform")
}
func (p *unsupportedPlatform) DisableKillSwitch(ctx context.Context) error { return nil }
