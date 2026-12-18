// Package engine embeds xray-core in-process: starts/stops instances, pings servers,
// downloads geo assets and reports traffic counters.
package engine

import (
	"errors"
	"io"
	stdlog "log"
	"os"
	"path/filepath"
	"strconv"
	"sync"
	"sync/atomic"
	"time"

	applog "github.com/xtls/xray-core/app/log"
	xlog "github.com/xtls/xray-core/common/log"
	"github.com/xtls/xray-core/core"
	_ "github.com/xtls/xray-core/main/distro/all"
	_ "github.com/xtls/xray-core/proxy/tun"

	"onebox/core/internal/logx"
	"onebox/core/internal/model"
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
