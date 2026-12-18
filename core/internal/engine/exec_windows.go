//go:build windows

package engine

import (
	"errors"
	"os"
	"os/exec"
)

func tunExtraFile(tunFd int) (*os.File, error) {
	if tunFd < 0 {
		return nil, nil
	}
	return nil, errors.New("passing a tun fd is not supported on Windows")
}

func terminateProcess(cmd *exec.Cmd) error {
	return cmd.Process.Kill()
}
