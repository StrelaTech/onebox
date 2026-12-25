package engine

import (
	"context"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"strconv"
	"strings"
	"time"

	"golang.org/x/net/icmp"
	"golang.org/x/net/ipv4"
	"golang.org/x/net/proxy"

	"onebox/core/internal/model"
	"onebox/core/internal/xraycfg"
)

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

func freeLocalPort() (int, error) {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return 0, err
	}
	defer ln.Close()
	return ln.Addr().(*net.TCPAddr).Port, nil
}

// startTempProcess launches a short-lived xray process for a ping probe.
func (e *Engine) startTempProcess(cfg string, st model.Settings) (*exec.Cmd, string, error) {
	e.EnsureGeo(st)
	cfgPath, err := e.writeConfig(cfg)
	if err != nil {
		return nil, "", err
	}
	cmd, extra, err := e.buildCommand(cfgPath, -1, false)
	if err != nil {
		_ = os.Remove(cfgPath)
		return nil, "", err
	}
	if extra != nil {
		extra.Close()
	}
	if err := cmd.Start(); err != nil {
		_ = os.Remove(cfgPath)
		return nil, "", err
	}
	return cmd, cfgPath, nil
}

func (e *Engine) httpPing(method model.PingMethod, server model.Server, st model.Settings, timeout time.Duration) (int64, error) {
	e.mu.Lock()
	running := e.cmd != nil
	e.mu.Unlock()
	if running {
		return 0, errors.New("disconnect VPN first")
	}

	port, err := freeLocalPort()
	if err != nil {
		return 0, err
	}
	cfg := xraycfg.WithSocksOn(xraycfg.Build(server, st.BlockAds, st.Network), port)
	cmd, cfgPath, err := e.startTempProcess(cfg, st)
	if err != nil {
		return 0, err
	}
	defer func() {
		_ = terminateProcess(cmd)
		_ = cmd.Wait()
		_ = os.Remove(cfgPath)
	}()

	socksAddr := net.JoinHostPort("127.0.0.1", strconv.Itoa(port))
	readyDeadline := time.Now().Add(timeout)
	if max := time.Now().Add(4 * time.Second); max.Before(readyDeadline) {
		readyDeadline = max
	}
	ready := false
	for time.Now().Before(readyDeadline) {
		conn, err := net.DialTimeout("tcp", socksAddr, 150*time.Millisecond)
		if err == nil {
			_ = conn.Close()
			ready = true
			break
		}
		time.Sleep(50 * time.Millisecond)
	}
	if !ready {
		return 0, errors.New("xray local socks inbound did not start")
	}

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

	baseDialer := &net.Dialer{Timeout: timeout}
	dialer, err := proxy.SOCKS5("tcp", socksAddr, nil, baseDialer)
	if err != nil {
		return 0, err
	}
	httpMode := strings.ToLower(strings.TrimSpace(st.PingHTTPMode))
	attempts := 1
	if httpMode == "double" {
		attempts = 2
	}
	keepAlive := httpMode == "keep-alive"
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()
	transport := &http.Transport{
		ForceAttemptHTTP2: true,
		DisableKeepAlives: !keepAlive,
		DialContext: func(ctx context.Context, network, addr string) (net.Conn, error) {
			if cd, ok := dialer.(proxy.ContextDialer); ok {
				return cd.DialContext(ctx, network, addr)
			}
			return dialer.Dial(network, addr)
		},
	}
	defer transport.CloseIdleConnections()
	client := &http.Client{
		Transport: transport,
		Timeout:   timeout,
		CheckRedirect: func(*http.Request, []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
	best := int64(-1)
	for i := 0; i < attempts; i++ {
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
		if best < 0 || elapsed < best {
			best = elapsed
		}
	}
	if best < 0 {
		best = 0
	}
	return best, nil
}
