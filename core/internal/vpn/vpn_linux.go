//go:build linux && !android

package vpn

import (
	"context"
	"fmt"
	"os/exec"
	"strings"
	"sync"

	"golang.org/x/sys/unix"

	"onebox/core/internal/logx"
)

const (
	linuxTunAddress   = "172.19.0.1"
	linuxTunAddressV6 = "fd00::1"
	linuxTable        = "100"
)

type linuxPlatform struct {
	log *logx.Logger
	mu  sync.Mutex
	cur *linuxSession
}

type linuxSession struct {
	name           string
	fd             int
	serverAddress  string
	excludedRoutes []string
	dnsConfigured  bool
	configured     bool
}

// New creates the platform implementation for the current OS.
func New(log *logx.Logger, tunSocket string) Platform {
	return &linuxPlatform{log: log}
}

func runCmd(name string, args ...string) error {
	cmd := exec.Command(name, args...)
	out, err := cmd.CombinedOutput()
	if err != nil {
		return fmt.Errorf("%s %s: %v: %s", name, strings.Join(args, " "), err, strings.TrimSpace(string(out)))
	}
	return nil
}

func runCmdQuiet(name string, args ...string) {
	_ = exec.Command(name, args...).Run()
}

func openTunDev(name string) (int, error) {
	if len(name) == 0 || len(name) >= unix.IFNAMSIZ {
		return -1, fmt.Errorf("invalid tun name %q", name)
	}
	fd, err := unix.Open("/dev/net/tun", unix.O_RDWR|unix.O_CLOEXEC, 0)
	if err != nil {
		return -1, fmt.Errorf("open /dev/net/tun: %w (root/CAP_NET_ADMIN required)", err)
	}
	ifr, err := unix.NewIfreq(name)
	if err != nil {
		_ = unix.Close(fd)
		return -1, err
	}
	ifr.SetUint16(unix.IFF_TUN | unix.IFF_NO_PI)
	if err := unix.IoctlIfreq(fd, unix.TUNSETIFF, ifr); err != nil {
		_ = unix.Close(fd)
		return -1, fmt.Errorf("ioctl TUNSETIFF: %w", err)
	}
	// Non-blocking fd is required by xray-core's tun inbound.
	if err := unix.SetNonblock(fd, true); err != nil {
		_ = unix.Close(fd)
		return -1, err
	}
	return fd, nil
}

func (p *linuxPlatform) OpenTun(ctx context.Context, opts Options) (int, error) {
	p.mu.Lock()
	defer p.mu.Unlock()
	if opts.TunName == "" {
		opts.TunName = "onebox0"
	}
	if opts.MTU <= 0 {
		opts.MTU = 1500
	}
	fd, err := openTunDev(opts.TunName)
	if err != nil {
		return -1, err
	}
	s := &linuxSession{
		name:           opts.TunName,
		fd:             fd,
		serverAddress:  opts.ServerAddress,
		excludedRoutes: opts.ExcludedRoutes,
	}
	if err := p.configure(s, opts.MTU); err != nil {
		s.close(p.log)
		return -1, err
	}
	p.cur = s
	p.log.I("vpn: tun %s up (fd=%d, mtu=%d)", s.name, fd, opts.MTU)
	return fd, nil
}

func (p *linuxPlatform) configure(s *linuxSession, mtu int) error {
	if err := runCmd("ip", "link", "set", "dev", s.name, "mtu", fmt.Sprint(mtu), "up"); err != nil {
		return fmt.Errorf("tun up: %w", err)
	}
	if err := runCmd("ip", "addr", "add", linuxTunAddress+"/32", "dev", s.name); err != nil {
		return fmt.Errorf("tun addr: %w", err)
	}
	runCmdQuiet("ip", "-6", "addr", "add", linuxTunAddressV6+"/128", "dev", s.name)
	runCmdQuiet("ip", "rule", "del", "priority", "100", "lookup", linuxTable)
	runCmdQuiet("ip", "route", "flush", "table", linuxTable)
	if err := runCmd("ip", "route", "replace", "default", "dev", s.name, "table", linuxTable); err != nil {
		return fmt.Errorf("tun route: %w", err)
	}
	runCmdQuiet("ip", "-6", "route", "replace", "default", "dev", s.name, "table", linuxTable)
	if err := runCmd("ip", "rule", "add", "priority", "100", "lookup", linuxTable); err != nil {
		return fmt.Errorf("tun rule: %w", err)
	}
	if isIPLiteral(s.serverAddress) {
		runCmdQuiet("ip", "rule", "add", "priority", "50", "to", s.serverAddress, "lookup", "main")
	}
	for _, r := range s.excludedRoutes {
		runCmdQuiet("ip", "rule", "add", "priority", "50", "to", r, "lookup", "main")
	}
	if _, err := exec.LookPath("resolvectl"); err == nil {
		if runCmd("resolvectl", "dns", s.name, "1.1.1.1", "8.8.8.8") == nil {
			_ = runCmd("resolvectl", "domain", s.name, "~.")
			s.dnsConfigured = true
		}
	}
	s.configured = true
	return nil
}

func (s *linuxSession) close(log *logx.Logger) {
	if s.dnsConfigured {
		runCmdQuiet("resolvectl", "revert", s.name)
		s.dnsConfigured = false
	}
	if s.configured {
		if isIPLiteral(s.serverAddress) {
			runCmdQuiet("ip", "rule", "del", "priority", "50", "to", s.serverAddress, "lookup", "main")
		}
		for _, r := range s.excludedRoutes {
			runCmdQuiet("ip", "rule", "del", "priority", "50", "to", r, "lookup", "main")
		}
		runCmdQuiet("ip", "rule", "del", "priority", "100", "lookup", linuxTable)
		runCmdQuiet("ip", "route", "flush", "table", linuxTable)
		s.configured = false
	}
	if s.fd >= 0 {
		_ = unix.Close(s.fd)
		s.fd = -1
	}
	runCmdQuiet("ip", "link", "del", s.name)
	log.I("vpn: tun %s closed", s.name)
}

func (p *linuxPlatform) AfterStart(ctx context.Context, opts Options) error { return nil }

func (p *linuxPlatform) Close(keep bool) {
	p.mu.Lock()
	defer p.mu.Unlock()
	if p.cur != nil {
		p.cur.close(p.log)
		p.cur = nil
	}
}

func (p *linuxPlatform) EnableKillSwitch(ctx context.Context, opts Options) error {
	serverRule := ""
	if isIPLiteral(opts.ServerAddress) {
		serverRule = fmt.Sprintf("add rule inet onebox output ip daddr %s accept", opts.ServerAddress)
	}
	name := opts.TunName
	if name == "" {
		name = "onebox0"
	}
	script := strings.Join([]string{
		"add table inet onebox",
		"add chain inet onebox output { type filter hook output priority 0; policy drop; }",
		`add rule inet onebox output oifname "lo" accept`,
		fmt.Sprintf(`add rule inet onebox output oifname "%s" accept`, name),
		"add rule inet onebox output ct state established,related accept",
		serverRule,
	}, "\n")
	runCmdQuiet("nft", "delete", "table", "inet", "onebox")
	cmd := exec.CommandContext(ctx, "nft", "-f", "-")
	cmd.Stdin = strings.NewReader(script)
	if out, err := cmd.CombinedOutput(); err != nil {
		return fmt.Errorf("nft kill switch: %v: %s", err, strings.TrimSpace(string(out)))
	}
	p.log.I("vpn: Kill Switch enabled (nftables table inet onebox)")
	return nil
}

func (p *linuxPlatform) DisableKillSwitch(ctx context.Context) error {
	cmd := exec.CommandContext(ctx, "nft", "delete", "table", "inet", "onebox")
	if out, err := cmd.CombinedOutput(); err != nil {
		txt := string(out)
		if !strings.Contains(txt, "No such file") {
			return fmt.Errorf("nft disable: %v: %s", err, strings.TrimSpace(txt))
		}
	}
	p.log.I("vpn: Kill Switch disabled")
	return nil
}
