// Package engine runs an external xray binary as a child process: starts/stops
// instances, pings servers, downloads geo assets and reports traffic counters.
package engine

import (
	"bytes"
	"errors"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"onebox/core/internal/logx"
	"onebox/core/internal/model"
)

// Engine owns the external xray process.
type Engine struct {
	mu       sync.Mutex
	geoMu    sync.Mutex
	cmd      *exec.Cmd
	done     chan struct{}
	stopping bool
	cfgPath  string

	dataDir string
	geoDir  string
	xrayBin string
	log     *logx.Logger

	stateMu sync.RWMutex
	status  model.VpnStatus

	pingMu sync.Mutex
	pings  map[string]model.PingState

	onStatus func(model.VpnStatus)
	onPing   func(id string, state model.PingState)

	versionOnce sync.Once
	version     string

	// session traffic
	baseRx atomic.Uint64
	baseTx atomic.Uint64
}

// New creates an engine that launches the xray binary at xrayBin (or an
// auto-detected location when empty).
func New(dataDir string, log *logx.Logger, xrayBin string) *Engine {
	geo := filepath.Join(dataDir, "xray")
	_ = os.MkdirAll(geo, 0o755)
	return &Engine{
		dataDir: dataDir,
		geoDir:  geo,
		xrayBin: resolveXrayBin(xrayBin),
		log:     log,
		status:  model.VpnStatus{State: model.StatusStopped},
		pings:   map[string]model.PingState{},
	}
}

// ResolveXrayBin finds the xray binary using an explicit path, the
// ONEBOX_XRAY_BINARY environment variable or the usual locations next to the app.
func ResolveXrayBin(explicit string) string { return resolveXrayBin(explicit) }

func resolveXrayBin(explicit string) string {
	if strings.TrimSpace(explicit) != "" {
		return explicit
	}
	if env := strings.TrimSpace(os.Getenv("ONEBOX_XRAY_BINARY")); env != "" {
		return env
	}
	name := "xray"
	if runtime.GOOS == "windows" {
		name = "xray.exe"
	}
	var dirs []string
	if exe, err := os.Executable(); err == nil {
		d := filepath.Dir(exe)
		dirs = append(dirs, d, filepath.Join(d, "lib"), filepath.Join(d, "data"))
	}
	if wd, err := os.Getwd(); err == nil {
		dirs = append(dirs, wd, filepath.Join(wd, "core"), filepath.Join(wd, "..", "core"))
	}
	for _, d := range dirs {
		p := filepath.Join(d, name)
		if st, err := os.Stat(p); err == nil && !st.IsDir() {
			return p
		}
	}
	return name
}

func (e *Engine) SetCallbacks(onStatus func(model.VpnStatus), onPing func(string, model.PingState)) {
	e.onStatus = onStatus
	e.onPing = onPing
}

// Version returns the version reported by the external xray binary.
func (e *Engine) Version() string {
	e.versionOnce.Do(func() {
		out, err := exec.Command(e.xrayBin, "version").Output()
		if err != nil {
			e.version = ""
			return
		}
		for _, line := range strings.Split(string(out), "\n") {
			line = strings.TrimSpace(line)
			if line == "" {
				continue
			}
			fields := strings.Fields(line)
			if len(fields) >= 2 && strings.EqualFold(fields[0], "Xray") {
				e.version = fields[1]
			} else {
				e.version = line
			}
			return
		}
	})
	return e.version
}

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
	return e.cmd != nil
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

type lineWriter struct {
	mu  sync.Mutex
	buf bytes.Buffer
	log *logx.Logger
}

func (w *lineWriter) Write(p []byte) (int, error) {
	w.mu.Lock()
	defer w.mu.Unlock()
	w.buf.Write(p)
	for {
		data := w.buf.Bytes()
		i := bytes.IndexByte(data, '\n')
		if i < 0 {
			break
		}
		line := strings.TrimSpace(string(data[:i]))
		w.buf.Next(i + 1)
		if line != "" && w.log != nil {
			w.log.I("xray: %s", line)
		}
	}
	return len(p), nil
}

func (e *Engine) writeConfig(cfg string) (string, error) {
	f, err := os.CreateTemp(e.dataDir, "xray-*.json")
	if err != nil {
		return "", err
	}
	name := f.Name()
	if _, err := io.WriteString(f, cfg); err != nil {
		f.Close()
		_ = os.Remove(name)
		return "", err
	}
	if err := f.Close(); err != nil {
		_ = os.Remove(name)
		return "", err
	}
	return name, nil
}

func (e *Engine) buildCommand(cfgPath string, tunFd int, logOutput bool) (*exec.Cmd, *os.File, error) {
	cmd := exec.Command(e.xrayBin, "run", "-c", cfgPath)
	cmd.Dir = e.dataDir
	env := append(os.Environ(), "xray.location.asset="+e.geoDir)
	if tunFd >= 0 {
		env = append(env, "xray.tun.fd=3")
	}
	cmd.Env = env
	extra, err := tunExtraFile(tunFd)
	if err != nil {
		return nil, nil, err
	}
	if extra != nil {
		cmd.ExtraFiles = []*os.File{extra}
	}
	if logOutput {
		w := &lineWriter{log: e.log}
		cmd.Stdout = w
		cmd.Stderr = w
	} else {
		cmd.Stdout = io.Discard
		cmd.Stderr = io.Discard
	}
	return cmd, extra, nil
}

func (e *Engine) startProcessLocked(cfg string, tunFd int, st model.Settings) error {
	if e.cmd != nil {
		return errors.New("xray is already running")
	}
	e.EnsureGeo(st)
	cfgPath, err := e.writeConfig(cfg)
	if err != nil {
		return err
	}
	cmd, extra, err := e.buildCommand(cfgPath, tunFd, true)
	if err != nil {
		_ = os.Remove(cfgPath)
		return err
	}
	if err := cmd.Start(); err != nil {
		if extra != nil {
			extra.Close()
		}
		_ = os.Remove(cfgPath)
		return err
	}
	if extra != nil {
		extra.Close()
	}
	e.cmd = cmd
	e.cfgPath = cfgPath
	e.stopping = false
	done := make(chan struct{})
	e.done = done
	rx, tx := readNetDev()
	e.baseRx.Store(rx)
	e.baseTx.Store(tx)
	go e.waitProcess(cmd, done)
	return nil
}

func (e *Engine) waitProcess(cmd *exec.Cmd, done chan struct{}) {
	err := cmd.Wait()
	close(done)
	e.mu.Lock()
	if e.cmd != cmd {
		e.mu.Unlock()
		return
	}
	e.cmd = nil
	e.done = nil
	stopping := e.stopping
	e.stopping = false
	if e.cfgPath != "" {
		_ = os.Remove(e.cfgPath)
		e.cfgPath = ""
	}
	e.mu.Unlock()
	if stopping {
		return
	}
	if err != nil {
		e.log.W("engine: xray exited: %v", err)
		e.setStatus(model.VpnStatus{State: model.StatusError, Message: "xray exited: " + err.Error()})
	} else {
		e.log.W("engine: xray exited")
		e.setStatus(model.VpnStatus{State: model.StatusStopped})
	}
}

// Start starts the instance with a complete config. tunFd < 0 means no fd is passed
// (Windows creates the Wintun adapter itself).
func (e *Engine) Start(cfg string, tunFd int, st model.Settings) error {
	e.mu.Lock()
	if e.cmd != nil {
		e.mu.Unlock()
		return errors.New("xray is already running")
	}
	e.setStatus(model.VpnStatus{State: model.StatusStarting})
	err := e.startProcessLocked(cfg, tunFd, st)
	e.mu.Unlock()
	if err != nil {
		e.setStatus(model.VpnStatus{State: model.StatusError, Message: err.Error()})
		return err
	}
	e.log.I("engine: xray started (%s, version %s)", e.xrayBin, e.Version())
	e.setStatus(model.VpnStatus{State: model.StatusRunning})
	return nil
}

// Stop stops the running instance, waiting at most timeout.
func (e *Engine) Stop(timeout time.Duration) bool {
	e.mu.Lock()
	cmd := e.cmd
	done := e.done
	if cmd == nil {
		e.mu.Unlock()
		e.setStatus(model.VpnStatus{State: model.StatusStopped})
		return true
	}
	e.stopping = true
	e.mu.Unlock()

	if cmd.Process != nil {
		_ = terminateProcess(cmd)
	}
	stopped := true
	if timeout > 0 {
		select {
		case <-done:
		case <-time.After(timeout):
			stopped = false
			if cmd.Process != nil {
				_ = cmd.Process.Kill()
			}
			<-done
		}
	} else {
		<-done
	}
	if !stopped {
		e.log.W("engine: stop timed out after %v, process killed", timeout)
	} else {
		e.log.I("engine: xray stopped")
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
