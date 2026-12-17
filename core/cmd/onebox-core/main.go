// Command onebox-core is the OneBox background daemon: it owns all app logic
// and exposes JSON-RPC over a loopback WebSocket.
package main

import (
	"context"
	"encoding/json"
	"flag"
	"fmt"
	"os"
	"os/signal"
	"path/filepath"
	"syscall"

	"onebox/core/internal/logx"
	"onebox/core/internal/server"
	"onebox/core/internal/service"
)

var version = "26.1.1"

func main() {
	var (
		dataDir   = flag.String("data-dir", "", "application data directory")
		tunSocket = flag.String("tun-socket", "", "Unix socket where Android VpnService sends the tun fd")
		autoStart = flag.Bool("autostart", false, "apply boot auto-connect / Kill Switch from saved settings")
		showVer   = flag.Bool("version", false, "print version and exit")
	)
	flag.Parse()

	if *showVer {
		fmt.Printf("onebox-core %s (xray-core embedded)\n", version)
		return
	}

	dir := *dataDir
	if dir == "" {
		if d, err := os.UserConfigDir(); err == nil {
			dir = filepath.Join(d, "OneBox")
		} else {
			dir = "onebox-data"
		}
	}
	if err := os.MkdirAll(dir, 0o755); err != nil {
		fmt.Fprintf(os.Stderr, "onebox-core: data dir: %v\n", err)
		os.Exit(1)
	}

	log, err := logx.Open(dir)
	if err != nil {
		fmt.Fprintf(os.Stderr, "onebox-core: log: %v\n", err)
		os.Exit(1)
	}
	log.I("onebox-core %s starting (data=%s)", version, dir)

	svc, err := service.New(dir, log, *tunSocket)
	if err != nil {
		log.E("init failed: %v", err)
		fmt.Fprintf(os.Stderr, "onebox-core: init: %v\n", err)
		os.Exit(1)
	}

	ctx, cancel := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer cancel()
	svc.StartScheduler(ctx)
	if *autoStart {
		go svc.AutoStart()
	}

	srv := server.New(svc)
	err = srv.Listen(ctx)
	if err != nil {
		log.E("server error: %v", err)
		// Clean up active connection on shutdown.
		_ = svc.Disconnect()
		os.Exit(1)
	}
	_ = svc.Disconnect()
	log.I("onebox-core stopped")
}

// Ensure encoding/json stays referenced for build tags in minimal builds.
var _ = json.Marshal
