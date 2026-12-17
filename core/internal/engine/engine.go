// Package engine embeds xray-core in-process: starts/stops instances, pings servers,
// downloads geo assets and reports traffic counters.
package engine

import (
	"context"
	"errors"
	"fmt"
	"io"
	stdlog "log"
	"net"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	applog "github.com/xtls/xray-core/app/log"
	xlog "github.com/xtls/xray-core/common/log"
	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/core"
	_ "github.com/xtls/xray-core/main/distro/all"
	_ "github.com/xtls/xray-core/proxy/tun"
	"golang.org/x/net/icmp"
	"golang.org/x/net/ipv4"

	"onebox/core/internal/logx"
	"onebox/core/internal/model"
	"onebox/core/internal/xraycfg"
)

type quietHandler struct{}

func (quietHandler) Handle(xlog.Message) {}

var quietOnce sync.Once

func setQuiet() {
	quietOnce.Do(func() {
		applog.RegisterHandlerCreator(applog.LogType_Console, func(
			applog.LogType, applog.HandlerCreatorOptions,
		) (xlog.Handler, error) {
			return quietHandler{}, nil
		})
		xlog.RegisterHandler(quietHandler{})
		stdlog.SetOutput(io.Discard)
	})
}

// Engine owns the xray-core instance.
type Engine struct {
	mu      sync.Mutex
	inst    *core.Instance
	dataDir string
	geoDir  string
	log     *logx.Logger

	stateMu sync.RWMutex
	status  model.VpnStatus

	pingMu sync.Mutex
	pings  map[string]model.PingState

	onStatus func(model.VpnStatus)
	onPing   func(id string, state model.PingState)

	// session traffic
	baseRx atomic.Uint64
	baseTx atomic.Uint64
}

// New creates an engine.
func New(dataDir string, log *logx.Logger) *Engine {
	geo := filepath.Join(dataDir, "xray")
	_ = os.MkdirAll(geo, 0o755)
	setQuiet()
	return &Engine{
		dataDir: dataDir,
		geoDir:  geo,
		log:     log,
		status:  model.VpnStatus{State: model.StatusStopped},
		pings:   map[string]model.PingState{},
	}
}

func (e *Engine) SetCallbacks(onStatus func(model.VpnStatus), onPing func(string, model.PingState)) {
	e.onStatus = onStatus
	e.onPing = onPing
}

// Version returns the embedded xray-core version.
func (e *Engine) Version() string { return core.Version() }

// Status returns the current VPN status.
func (e *Engine) Status() model.VpnStatus {
	e.stateMu.RLock()
	defer e.stateMu.RUnlock()
	return e.status
}

func (e *Engine) setStatus(st model.VpnStatus) {
	e.stateMu.Lock()
	e.status = st
	e.stateMu.Unlock()
	if e.onStatus != nil {
		e.onStatus(st)
	}
}

// IsRunning reports whether the main instance is running.
func (e *Engine) IsRunning() bool {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.inst != nil
}

// Pings returns a copy of all ping states.
func (e *Engine) Pings() map[string]model.PingState {
	e.pingMu.Lock()
	defer e.pingMu.Unlock()
	out := make(map[string]model.PingState, len(e.pings))
	for k, v := range e.pings {
		out[k] = v
	}
	return out
}

func (e *Engine) setPing(id string, st model.PingState) {
	e.pingMu.Lock()
	e.pings[id] = st
	e.pingMu.Unlock()
	if e.onPing != nil {
		e.onPing(id, st)
	}
}

// EnsureGeo downloads geoip.dat/geosite.dat lazily and points xray at the directory.
func (e *Engine) EnsureGeo() {
	dir := e.geoDir
	_ = os.MkdirAll(dir, 0o755)
	sources := map[string][]string{
		"geoip.dat": {
			"https://fastly.jsdelivr.net/gh/v2fly/geoip@release/geoip.dat",
			"https://github.com/v2fly/geoip/raw/release/geoip.dat",
			"https://raw.githubusercontent.com/v2fly/geoip/release/geoip.dat",
			"https://fastly.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/geoip.dat",
		},
		"geosite.dat": {
			"https://fastly.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/geosite.dat",
			"https://github.com/v2fly/domain-list-community/releases/latest/download/dlc.dat",
			"https://github.com/Loyalsoldier/v2ray-rules-dat/raw/release/geosite.dat",
			"https://raw.githubusercontent.com/Loyalsoldier/v2ray-rules-dat/release/geosite.dat",
		},
	}
	for name, urls := range sources {
		target := filepath.Join(dir, name)
		if st, err := os.Stat(target); err == nil && st.Size() > 0 {
			continue
		}
		ok := false
		for _, u := range urls {
			if downloadFile(u, target, 1024) {
				e.log.I("GeoAssets: %s downloaded from %s", name, u)
				ok = true
				break
			}
		}
		if !ok {
			e.log.W("GeoAssets: %s could not be downloaded", name)
		}
	}
	_ = os.Setenv("xray.location.asset", dir)
}

func downloadFile(rawURL, target string, minBytes int64) bool {
	part := target + ".part"
	defer os.Remove(part)
	client := &http.Client{Timeout: 90 * time.Second}
	req, err := http.NewRequest(http.MethodGet, rawURL, nil)
	if err != nil {
		return false
	}
	req.Header.Set("User-Agent", "OneBox/geo-assets")
	resp, err := client.Do(req)
	if err != nil || resp.StatusCode < 200 || resp.StatusCode >= 300 {
		if resp != nil {
			resp.Body.Close()
		}
		return false
	}
	defer resp.Body.Close()
	f, err := os.Create(part)
	if err != nil {
		return false
	}
	_, cpErr := io.Copy(f, resp.Body)
	closeErr := f.Close()
	if cpErr != nil || closeErr != nil {
		return false
	}
	if st, err := os.Stat(part); err != nil || st.Size() < minBytes {
		return false
	}
	_ = os.Remove(target)
	return os.Rename(part, target) == nil
}

func (e *Engine) startInstanceLocked(cfg string, tunFd int) error {
	if e.inst != nil {
		return errors.New("xray is already running")
	}
	e.EnsureGeo()
	if tunFd >= 0 {
		_ = os.Setenv("xray.tun.fd", strconv.Itoa(tunFd))
	} else {
		_ = os.Unsetenv("xray.tun.fd")
	}
	inst, err := core.StartInstance("json", []byte(cfg))
	if err != nil {
		return err
	}
	e.inst = inst
	rx, tx := readNetDev()
	e.baseRx.Store(rx)
	e.baseTx.Store(tx)
	return nil
}

// Start starts the instance with a complete config. tunFd < 0 means no fd is passed
// (Windows creates the Wintun adapter itself).
func (e *Engine) Start(cfg string, tunFd int) error {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.inst != nil {
		return errors.New("xray is already running")
	}
	e.setStatus(model.VpnStatus{State: model.StatusStarting})
	if err := e.startInstanceLocked(cfg, tunFd); err != nil {
		e.setStatus(model.VpnStatus{State: model.StatusError, Message: err.Error()})
		return err
	}
	e.log.I("engine: xray-core started (version %s)", core.Version())
	e.setStatus(model.VpnStatus{State: model.StatusRunning})
	return nil
}

// Stop stops the running instance, waiting at most timeout.
func (e *Engine) Stop(timeout time.Duration) bool {
	done := make(chan bool, 1)
	go func() {
		e.mu.Lock()
		defer e.mu.Unlock()
		if e.inst == nil {
			done <- true
			return
		}
		err := e.inst.Close()
		e.inst = nil
		if err != nil {
			e.log.W("engine: close error: %v", err)
		} else {
			e.log.I("engine: xray-core stopped")
		}
		done <- true
	}()
	stopped := true
	if timeout > 0 {
		select {
		case <-done:
		case <-time.After(timeout):
			stopped = false
		}
	} else {
		<-done
	}
	if !stopped {
		e.log.W("engine: stop timed out after %v", timeout)
	}
	e.setStatus(model.VpnStatus{State: model.StatusStopped})
	return stopped
}

// MarkError sets error status (e.g. VPN permission revoked).
func (e *Engine) MarkError(msg string) {
	e.setStatus(model.VpnStatus{State: model.StatusError, Message: msg})
}

// MarkStopped sets stopped status.
func (e *Engine) MarkStopped() {
	e.setStatus(model.VpnStatus{State: model.StatusStopped})
}

// Traffic returns rx/tx bytes since session start.
func (e *Engine) Traffic() (uint64, uint64) {
	rx, tx := readNetDev()
	baseRx := e.baseRx.Load()
	baseTx := e.baseTx.Load()
	var drx, dtx uint64
	if rx > baseRx {
		drx = rx - baseRx
	}
	if tx > baseTx {
		dtx = tx - baseTx
	}
	return drx, dtx
}

// readNetDev sums bytes over non-loopback interfaces from /proc/self/net/dev.
func readNetDev() (rx, tx uint64) {
	b, err := os.ReadFile("/proc/self/net/dev")
	if err != nil {
		return 0, 0
	}
	for i, line := range strings.Split(string(b), "\n") {
		if i < 2 {
			continue
		}
		parts := strings.SplitN(line, ":", 2)
		if len(parts) != 2 {
			continue
		}
		name := strings.TrimSpace(parts[0])
		if name == "" || name == "lo" {
			continue
		}
		fields := strings.Fields(parts[1])
		if len(fields) < 9 {
			continue
		}
		r, _ := strconv.ParseUint(fields[0], 10, 64)
		t, _ := strconv.ParseUint(fields[8], 10, 64)
		rx += r
		tx += t
	}
	return rx, tx
}

// PingAsync starts pinging a server in the background.
func (e *Engine) PingAsync(server model.Server, st model.Settings) {
	e.pingMu.Lock()
	if cur, ok := e.pings[server.ID]; ok && cur.State == model.PingInProgress {
		e.pingMu.Unlock()
		return
	}
	e.pings[server.ID] = model.PingState{State: model.PingInProgress}
	e.pingMu.Unlock()
	if e.onPing != nil {
		e.onPing(server.ID, model.PingState{State: model.PingInProgress})
	}
	timeout := time.Duration(st.PingTimeoutMs) * time.Millisecond
	if timeout <= 0 {
		timeout = 5 * time.Second
	}
	go func() {
		ms, err := e.pingServer(server, st, timeout)
		if err != nil {
			e.log.W("ping: %s failed: %v", server.Name, err)
			e.setPing(server.ID, model.PingState{State: model.PingFailed, Reason: err.Error()})
			return
		}
		e.log.I("ping: %s -> %d ms (%s)", server.Name, ms, st.PingMethod)
		e.setPing(server.ID, model.PingState{State: model.PingOK, Millis: ms})
	}()
}

// PingServer runs a synchronous ping (used by tests).
func (e *Engine) PingServer(server model.Server, st model.Settings) (int64, error) {
	timeout := time.Duration(st.PingTimeoutMs) * time.Millisecond
	if timeout <= 0 {
		timeout = 5 * time.Second
	}
	return e.pingServer(server, st, timeout)
}

func (e *Engine) pingServer(server model.Server, st model.Settings, timeout time.Duration) (int64, error) {
	if server.Protocol.IsDirect() {
		return tcpPing("1.1.1.1", 443, timeout)
	}
	switch st.PingMethod {
	case model.PingTCP:
		return tcpPing(server.Address, server.Port, timeout)
	case model.PingICMP:
		return icmpPing(server.Address, timeout)
	default:
		return e.httpPing(st.PingMethod, server, st, timeout)
	}
}

func tcpPing(target string, port int, timeout time.Duration) (int64, error) {
	if strings.TrimSpace(target) == "" {
		return 0, errors.New("empty target")
	}
	if port <= 0 {
		port = 443
	}
	start := time.Now()
	conn, err := net.DialTimeout("tcp", net.JoinHostPort(target, strconv.Itoa(port)), timeout)
	elapsed := time.Since(start).Milliseconds()
	if conn != nil {
		_ = conn.Close()
	}
	if err != nil {
		return 0, err
	}
	return elapsed, nil
}

func icmpPing(target string, timeout time.Duration) (int64, error) {
	if strings.TrimSpace(target) == "" {
		return 0, errors.New("empty target")
	}
	addr, err := net.ResolveIPAddr("ip4", target)
	if err != nil {
		return 0, err
	}
	if ms, err := icmpDatagramPing(addr.IP, timeout); err == nil {
		return ms, nil
	}
	return icmpExecPing(target, timeout)
}

func icmpDatagramPing(ip net.IP, timeout time.Duration) (int64, error) {
	conn, err := icmp.ListenPacket("udp4", "0.0.0.0")
	if err != nil {
		return 0, err
	}
	defer conn.Close()
	msg := icmp.Message{
		Type: ipv4.ICMPTypeEcho, Code: 0,
		Body: &icmp.Echo{ID: 0, Seq: 1, Data: []byte("onebox-ping")},
	}
	req, err := msg.Marshal(nil)
	if err != nil {
		return 0, err
	}
	start := time.Now()
	if _, err := conn.WriteTo(req, &net.IPAddr{IP: ip}); err != nil {
		return 0, err
	}
	_ = conn.SetReadDeadline(start.Add(timeout))
	reply := make([]byte, 1500)
	n, _, err := conn.ReadFrom(reply)
	if err != nil {
		return 0, err
	}
	parsed, err := icmp.ParseMessage(1, reply[:n])
	if err != nil {
		return 0, err
	}
	if parsed.Type != ipv4.ICMPTypeEchoReply {
		return 0, fmt.Errorf("unexpected icmp type %v", parsed.Type)
	}
	return time.Since(start).Milliseconds(), nil
}

func icmpExecPing(target string, timeout time.Duration) (int64, error) {
	bin, err := exec.LookPath("ping")
	if err != nil {
		bin = "/system/bin/ping"
		if _, err2 := os.Stat(bin); err2 != nil {
			return 0, errors.New("ping utility not found")
		}
	}
	seconds := int((timeout + time.Second - 1) / time.Second)
	if seconds < 1 {
		seconds = 1
	}
	ctx, cancel := context.WithTimeout(context.Background(), timeout+2*time.Second)
	defer cancel()
	start := time.Now()
	out, err := exec.CommandContext(ctx, bin, "-n", "-c", "1", "-W", strconv.Itoa(seconds), target).CombinedOutput()
	wall := time.Since(start).Milliseconds()
	if err != nil {
		return 0, fmt.Errorf("ping exit: %s", strings.TrimSpace(string(out)))
	}
	for _, line := range strings.Split(string(out), "\n") {
		i := strings.Index(line, "time=")
		if i < 0 {
			continue
		}
		fields := strings.Fields(line[i+5:])
		if len(fields) == 0 {
			continue
		}
		if v, err := strconv.ParseFloat(fields[0], 64); err == nil {
			return int64(v + 0.5), nil
		}
	}
	return wall, nil
}

func (e *Engine) httpPing(method model.PingMethod, server model.Server, st model.Settings, timeout time.Duration) (int64, error) {
	e.mu.Lock()
	if e.inst != nil {
		e.mu.Unlock()
		return 0, errors.New("disconnect VPN first")
	}
	cfg := xraycfg.Build(server, st.BlockAds, st.Network)
	if err := e.startInstanceLocked(cfg, -1); err != nil {
		e.mu.Unlock()
		return 0, err
	}
	inst := e.inst
	defer func() {
		if inst != nil {
			_ = inst.Close()
		}
		if e.inst == inst {
			e.inst = nil
		}
		e.mu.Unlock()
	}()
	if method == "" {
		method = model.PingProxyGet
	}
	httpMethod := http.MethodGet
	if method == model.PingProxyHead {
		httpMethod = http.MethodHead
	}
	probe := strings.TrimSpace(st.PingTestURL)
	if probe == "" {
		probe = model.DefaultPingTestURL
	}
	parsed, err := url.Parse(probe)
	if err != nil || parsed.Host == "" {
		probe = "https://" + net.JoinHostPort(server.Address, strconv.Itoa(server.Port)) + "/"
	}
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()
	transport := &http.Transport{
		ForceAttemptHTTP2: true,
		DisableKeepAlives: true,
		DialContext: func(ctx context.Context, network, addr string) (net.Conn, error) {
			dest, err := xnet.ParseDestination(network + ":" + addr)
			if err != nil {
				return nil, err
			}
			return core.Dial(ctx, inst, dest)
		},
	}
	client := &http.Client{
		Transport: transport,
		Timeout:   timeout,
		CheckRedirect: func(*http.Request, []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
	req, err := http.NewRequestWithContext(ctx, httpMethod, probe, nil)
	if err != nil {
		return 0, err
	}
	start := time.Now()
	resp, err := client.Do(req)
	elapsed := time.Since(start).Milliseconds()
	if err != nil {
		return 0, err
	}
	_, _ = io.Copy(io.Discard, resp.Body)
	resp.Body.Close()
	return elapsed, nil
}
