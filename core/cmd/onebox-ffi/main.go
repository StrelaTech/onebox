// Command onebox-ffi builds the C-shared library that exposes the Go core to
// the Flutter UI over FFI. The xray binary is launched as a separate process.
package main

/*
#include <stdint.h>
#include <stdlib.h>

typedef void (*onebox_event_cb)(void);
static uint64_t onebox_cb_ptr = 0;

static void onebox_store_cb(uint64_t cb) {
    onebox_cb_ptr = cb;
}

static void onebox_fire_cb(void) {
    if (onebox_cb_ptr != 0) {
        ((onebox_event_cb)(uintptr_t)onebox_cb_ptr)();
    }
}
*/
import "C"

import (
	"context"
	"encoding/json"
	"os"
	"sync"
	"unsafe"

	"onebox/core/internal/logx"
	"onebox/core/internal/rpc"
	"onebox/core/internal/service"
)

var (
	opMu       sync.Mutex
	stateMu    sync.Mutex
	svc        *service.Service
	dispatcher *rpc.Dispatcher
	cancelFn   context.CancelFunc

	lastErrMu sync.Mutex
	lastErr   string

	eventMu    sync.Mutex
	eventQueue []string
)

func setLastErr(msg string) {
	lastErrMu.Lock()
	lastErr = msg
	lastErrMu.Unlock()
}

func pushEvent(event string, data any) {
	b, err := json.Marshal(map[string]any{"event": event, "data": data})
	if err != nil {
		return
	}
	eventMu.Lock()
	eventQueue = append(eventQueue, string(b))
	eventMu.Unlock()
	C.onebox_fire_cb()
}

//export onebox_start
func onebox_start(dataDir, tunSocket, xrayBin *C.char) C.int {
	opMu.Lock()
	defer opMu.Unlock()

	stateMu.Lock()
	already := svc != nil
	stateMu.Unlock()
	if already {
		return 0
	}

	dir := ""
	if dataDir != nil {
		dir = C.GoString(dataDir)
	}
	socket := ""
	if tunSocket != nil {
		socket = C.GoString(tunSocket)
	}
	xray := ""
	if xrayBin != nil {
		xray = C.GoString(xrayBin)
	}
	if dir == "" {
		if d, err := os.UserConfigDir(); err == nil {
			dir = d + string(os.PathSeparator) + "OneBox"
		} else {
			dir = "onebox-data"
		}
	}
	if err := os.MkdirAll(dir, 0o755); err != nil {
		setLastErr(err.Error())
		return 1
	}
	log, err := logx.Open(dir)
	if err != nil {
		setLastErr(err.Error())
		return 1
	}
	log.I("onebox-ffi %s starting (data=%s, xray=%s)", rpc.AppVersion, dir, xray)
	newSvc, err := service.New(dir, log, socket, xray)
	if err != nil {
		log.E("init failed: %v", err)
		setLastErr(err.Error())
		return 1
	}
	ctx, cancel := context.WithCancel(context.Background())
	newSvc.StartScheduler(ctx)
	newSvc.SetEmitter(pushEvent)

	stateMu.Lock()
	svc = newSvc
	dispatcher = rpc.New(newSvc)
	cancelFn = cancel
	stateMu.Unlock()
	return 0
}

//export onebox_call
func onebox_call(method, params *C.char) *C.char {
	if method == nil {
		return C.CString(`{"error":"missing method"}`)
	}
	opMu.Lock()
	defer opMu.Unlock()

	stateMu.Lock()
	disp := dispatcher
	stateMu.Unlock()
	if disp == nil {
		return C.CString(`{"error":"core is not started"}`)
	}
	var raw json.RawMessage
	if params != nil {
		if s := C.GoString(params); s != "" && s != "null" {
			raw = json.RawMessage(s)
		}
	}
	result, err := disp.Call(C.GoString(method), raw)
	envelope := map[string]any{}
	if err != nil {
		envelope["error"] = err.Error()
	} else {
		envelope["result"] = result
	}
	b, mErr := json.Marshal(envelope)
	if mErr != nil {
		return C.CString(`{"error":"failed to encode response"}`)
	}
	return C.CString(string(b))
}

//export onebox_stop
func onebox_stop() {
	opMu.Lock()
	defer opMu.Unlock()

	stateMu.Lock()
	current := svc
	cancel := cancelFn
	svc = nil
	dispatcher = nil
	cancelFn = nil
	stateMu.Unlock()

	if cancel != nil {
		cancel()
	}
	if current != nil {
		_ = current.Disconnect()
		current.Log.I("onebox-ffi stopped")
	}
	eventMu.Lock()
	eventQueue = nil
	eventMu.Unlock()
}

//export onebox_autostart
func onebox_autostart() {
	stateMu.Lock()
	current := svc
	stateMu.Unlock()
	if current != nil {
		go current.AutoStart()
	}
}

//export onebox_set_event_callback
func onebox_set_event_callback(cb C.uint64_t) {
	C.onebox_store_cb(cb)
}

//export onebox_poll_event
func onebox_poll_event() *C.char {
	eventMu.Lock()
	if len(eventQueue) == 0 {
		eventMu.Unlock()
		return nil
	}
	msg := eventQueue[0]
	eventQueue = eventQueue[1:]
	eventMu.Unlock()
	return C.CString(msg)
}

//export onebox_last_error
func onebox_last_error() *C.char {
	lastErrMu.Lock()
	msg := lastErr
	lastErrMu.Unlock()
	if msg == "" {
		return nil
	}
	return C.CString(msg)
}

//export onebox_free
func onebox_free(ptr unsafe.Pointer) {
	C.free(ptr)
}


func main() {}
