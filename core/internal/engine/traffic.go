package engine

import (
	"os"
	"strconv"
	"strings"
)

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
