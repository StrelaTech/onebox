//go:build windows

package vpn

import (
	"context"
	"encoding/base64"
	"fmt"
	"os/exec"
	"strings"
	"sync"

	"onebox/core/internal/logx"
)

type windowsPlatform struct {
	log *logx.Logger
	mu  sync.Mutex

	killMutex  bool
	savedPolic []string
}

func New(log *logx.Logger, tunSocket string) Platform {
	return &windowsPlatform{log: log}
}

func powershell(ctx context.Context, script string) (string, error) {
	enc := base64.StdEncoding.EncodeToString([]byte(script))
	cmd := exec.CommandContext(ctx, "powershell", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-EncodedCommand", enc)
	out, err := cmd.CombinedOutput()
	if err != nil {
		return string(out), fmt.Errorf("powershell: %v: %s", err, strings.TrimSpace(string(out)))
	}
	return string(out), nil
}

func (p *windowsPlatform) OpenTun(ctx context.Context, opts Options) (int, error) {
	// xray-core's tun inbound creates the Wintun adapter by name itself.
	return -1, nil
}

func (p *windowsPlatform) AfterStart(ctx context.Context, opts Options) error {
	name := opts.TunName
	if name == "" {
		name = "onebox0"
	}
	safe := strings.ReplaceAll(name, "'", "''")
	// Give Wintun a moment to appear.
	script := fmt.Sprintf(`
$ErrorActionPreference = 'Stop'
for ($i = 0; $i -lt 50; $i++) {
  $a = Get-NetAdapter -Name '%s' -ErrorAction SilentlyContinue
  if ($a) { break }
  Start-Sleep -Milliseconds 100
}
Remove-NetIPAddress -InterfaceAlias '%s' -Confirm:$false -ErrorAction SilentlyContinue
New-NetIPAddress -InterfaceAlias '%s' -IPAddress '172.19.0.1' -PrefixLength 32 -ErrorAction Stop | Out-Null
New-NetIPAddress -InterfaceAlias '%s' -IPAddress 'fd00::1' -PrefixLength 128 -ErrorAction SilentlyContinue | Out-Null
Set-DnsClientServerAddress -InterfaceAlias '%s' -ServerAddresses '1.1.1.1','8.8.8.8' -ErrorAction SilentlyContinue
`, safe, safe, safe, safe, safe)
	var extra strings.Builder
	if isIPLiteral(opts.ServerAddress) {
		addr := strings.ReplaceAll(opts.ServerAddress, "'", "''")
		extra.WriteString(fmt.Sprintf(`
$orig = Find-NetRoute -RemoteIPAddress '%s' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($orig) {
  New-NetRoute -DestinationPrefix '%s/32' -InterfaceIndex $orig.InterfaceIndex -NextHop $orig.NextHop -ErrorAction SilentlyContinue | Out-Null
}
`, addr, addr))
	}
	for _, r := range opts.ExcludedRoutes {
		addr := strings.ReplaceAll(r, "'", "''")
		host := addr
		if i := strings.Index(addr, "/"); i >= 0 {
			host = addr[:i]
		}
		extra.WriteString(fmt.Sprintf(`
$ex = Find-NetRoute -RemoteIPAddress '%s' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($ex) {
  New-NetRoute -DestinationPrefix '%s' -InterfaceIndex $ex.InterfaceIndex -NextHop $ex.NextHop -ErrorAction SilentlyContinue | Out-Null
}
`, host, addr))
	}
	script += extra.String() + fmt.Sprintf(`
New-NetRoute -DestinationPrefix '0.0.0.0/0' -InterfaceAlias '%s' -NextHop '0.0.0.0' -RouteMetric 1 -ErrorAction Stop | Out-Null
New-NetRoute -DestinationPrefix '::/0' -InterfaceAlias '%s' -NextHop '::' -RouteMetric 1 -ErrorAction SilentlyContinue | Out-Null
`, safe, safe)
	if _, err := powershell(ctx, script); err != nil {
		return err
	}
	p.log.I("vpn: Windows tunnel %s configured", name)
	return nil
}

func (p *windowsPlatform) Close(keep bool) {
	// Wintun adapter disappears together with the xray instance.
}

func (p *windowsPlatform) EnableKillSwitch(ctx context.Context, opts Options) error {
	p.mu.Lock()
	defer p.mu.Unlock()
	if p.killMutex {
		return nil
	}
	out, err := powershell(ctx, `Get-NetFirewallProfile | ForEach-Object { $_.Name + '=' + $_.DefaultOutboundAction }`)
	if err != nil {
		return err
	}
	var saved []string
	for _, line := range strings.Split(out, "\n") {
		line = strings.TrimSpace(line)
		if i := strings.IndexByte(line, '='); i > 0 {
			saved = append(saved, line[:i]+"="+line[i+1:])
		}
	}
	name := opts.TunName
	if name == "" {
		name = "onebox0"
	}
	safe := strings.ReplaceAll(name, "'", "''")
	script := fmt.Sprintf(`
Set-NetFirewallProfile -Profile Domain,Private,Public -DefaultOutboundAction Block -ErrorAction Stop
Remove-NetFirewallRule -DisplayName 'OneBox-KillSwitch-Tun' -ErrorAction SilentlyContinue
Remove-NetFirewallRule -DisplayName 'OneBox-KillSwitch-Loopback' -ErrorAction SilentlyContinue
New-NetFirewallRule -DisplayName 'OneBox-KillSwitch-Tun' -Direction Outbound -Action Allow -InterfaceAlias '%s' -Profile Any -ErrorAction SilentlyContinue | Out-Null
New-NetFirewallRule -DisplayName 'OneBox-KillSwitch-Loopback' -Direction Outbound -Action Allow -RemoteAddress '127.0.0.1','::1' -Profile Any -ErrorAction Stop | Out-Null
`, safe)
	if _, err := powershell(ctx, script); err != nil {
		return err
	}
	p.savedPolic = saved
	p.killMutex = true
	p.log.I("vpn: Windows Kill Switch enabled")
	return nil
}

func (p *windowsPlatform) DisableKillSwitch(ctx context.Context) error {
	p.mu.Lock()
	defer p.mu.Unlock()
	if !p.killMutex {
		return nil
	}
	var script strings.Builder
	script.WriteString(`Remove-NetFirewallRule -DisplayName 'OneBox-KillSwitch-Tun' -ErrorAction SilentlyContinue
Remove-NetFirewallRule -DisplayName 'OneBox-KillSwitch-Loopback' -ErrorAction SilentlyContinue
`)
	for _, pair := range p.savedPolic {
		parts := strings.SplitN(pair, "=", 2)
		if len(parts) == 2 {
			script.WriteString(fmt.Sprintf("Set-NetFirewallProfile -Profile %s -DefaultOutboundAction %s -ErrorAction SilentlyContinue\n", parts[0], parts[1]))
		}
	}
	_, _ = powershell(ctx, script.String())
	p.killMutex = false
	p.savedPolic = nil
	p.log.I("vpn: Windows Kill Switch disabled")
	return nil
}
