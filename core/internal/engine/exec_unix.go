//go:build !windows

package engine

import (
	"os"
	"os/exec"
	"syscall"

	"golang.org/x/sys/unix"
)

// tunExtraFile duplicates tunFd so it can be passed to the child as fd 3
// without taking ownership of the original descriptor.
func tunExtraFile(tunFd int) (*os.File, error) {
	if tunFd < 0 {
		return nil, nil
	}
	dup, err := unix.Dup(tunFd)
	if err != nil {
		return nil, err
	}
	unix.CloseOnExec(dup)
	return os.NewFile(uintptr(dup), "tun"), nil
}

func terminateProcess(cmd *exec.Cmd) error {
	return cmd.Process.Signal(syscall.SIGTERM)
}
