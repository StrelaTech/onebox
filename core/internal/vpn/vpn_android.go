//go:build android

package vpn

import (
	"context"
	"fmt"
	"net"
	"os"
	"sync"
	"time"

	"golang.org/x/sys/unix"

	"onebox/core/internal/logx"
)

type androidPlatform struct {
	log       *logx.Logger
	tunSocket string

	mu        sync.Mutex
	cond      *sync.Cond
	fd        int
	listening bool

	drainStop chan struct{}
	draining  bool
}

// New creates the Android platform. tunSocket is the Unix socket where
// VpnService sends the detached tun fd via SCM_RIGHTS.
func New(log *logx.Logger, tunSocket string) Platform {
	p := &androidPlatform{log: log, tunSocket: tunSocket, fd: -1}
	p.cond = sync.NewCond(&p.mu)
	if tunSocket != "" {
		go p.listen()
	}
	return p
}

func (p *androidPlatform) listen() {
	_ = os.Remove(p.tunSocket)
	ln, err := net.ListenUnix("unix", &net.UnixAddr{Name: p.tunSocket, Net: "unix"})
	if err != nil {
		p.log.E("vpn: tun socket listen %s: %v", p.tunSocket, err)
		return
	}
	_ = os.Chmod(p.tunSocket, 0o600)
	p.log.I("vpn: tun socket ready at %s", p.tunSocket)
	for {
		conn, err := ln.AcceptUnix()
		if err != nil {
			return
		}
		p.handleConn(conn)
	}
}

func (p *androidPlatform) handleConn(conn *net.UnixConn) {
	defer conn.Close()
	raw, err := conn.SyscallConn()
	if err != nil {
		return
	}
	var fd int = -1
	var recvErr error
	_ = raw.Control(func(cfd uintptr) {
		buf := make([]byte, 16)
		oob := make([]byte, unix.CmsgSpace(4))
		_, oobn, _, _, e := unix.Recvmsg(int(cfd), buf, oob, 0)
		if e != nil {
			recvErr = e
			return
		}
		msgs, e := unix.ParseSocketControlMessage(oob[:oobn])
		if e != nil {
			recvErr = e
			return
		}
		for _, m := range msgs {
			fds, e := unix.ParseUnixRights(&m)
			if e == nil && len(fds) > 0 {
				fd = fds[0]
				break
			}
		}
		if fd < 0 && recvErr == nil {
			recvErr = fmt.Errorf("no fd in control message")
		}
	})
	if recvErr != nil || fd < 0 {
		p.log.W("vpn: tun socket receive failed: %v", recvErr)
		_, _ = conn.Write([]byte("err"))
		return
	}
	_ = unix.SetNonblock(fd, true)
	p.mu.Lock()
	old := p.fd
	p.fd = fd
	if p.draining {
		close(p.drainStop)
		p.draining = false
	}
	p.cond.Broadcast()
	p.mu.Unlock()
	if old >= 0 && old != fd {
		_ = unix.Close(old)
	}
	p.log.I("vpn: received tun fd %d from VpnService", fd)
	_, _ = conn.Write([]byte("ok"))
}

func (p *androidPlatform) OpenTun(ctx context.Context, opts Options) (int, error) {
	p.mu.Lock()
	if p.fd >= 0 {
		if p.draining {
			close(p.drainStop)
			p.draining = false
		}
		fd := p.fd
		p.mu.Unlock()
		return fd, nil
	}
	p.mu.Unlock()

	deadline := time.Now().Add(15 * time.Second)
	if d, ok := ctx.Deadline(); ok && d.Before(deadline) {
		deadline = d
	}
	done := make(chan struct{})
	go func() {
		select {
		case <-time.After(time.Until(deadline)):
			p.mu.Lock()
			p.cond.Broadcast()
			p.mu.Unlock()
		case <-done:
		}
	}()
	p.mu.Lock()
	for p.fd < 0 && time.Now().Before(deadline) {
		p.cond.Wait()
	}
	fd := p.fd
	p.mu.Unlock()
	close(done)
	if fd < 0 {
		return -1, fmt.Errorf("tun fd not received (start Android VpnService first)")
	}
	return fd, nil
}

func (p *androidPlatform) AfterStart(ctx context.Context, opts Options) error { return nil }

func (p *androidPlatform) Close(keep bool) {
	p.mu.Lock()
	defer p.mu.Unlock()
	if keep && p.fd >= 0 {
		if !p.draining {
			p.draining = true
			p.drainStop = make(chan struct{})
			go p.drain(p.fd, p.drainStop)
		}
		return
	}
	if p.draining {
		close(p.drainStop)
		p.draining = false
	}
	if p.fd >= 0 {
		_ = unix.Close(p.fd)
		p.fd = -1
	}
}

func (p *androidPlatform) drain(fd int, stop chan struct{}) {
	dup, err := unix.Dup(fd)
	if err != nil {
		return
	}
	_ = unix.SetNonblock(dup, true)
	buf := make([]byte, 32768)
	for {
		select {
		case <-stop:
			_ = unix.Close(dup)
			return
		default:
		}
		n, err := unix.Read(dup, buf)
		if err == unix.EAGAIN || err == unix.EINTR {
			time.Sleep(10 * time.Millisecond)
			continue
		}
		if err != nil || n <= 0 {
			time.Sleep(10 * time.Millisecond)
		}
	}
}

func (p *androidPlatform) EnableKillSwitch(ctx context.Context, opts Options) error {
	// Android Kill Switch is implemented by keeping the tun alive without xray:
	// all outbound packets enter the tun and are dropped while the app is not connected.
	p.log.I("vpn: Kill Switch enabled (Android tun hold)")
	return nil
}

func (p *androidPlatform) DisableKillSwitch(ctx context.Context) error {
	p.mu.Lock()
	defer p.mu.Unlock()
	if p.draining {
		close(p.drainStop)
		p.draining = false
	}
	p.log.I("vpn: Kill Switch disabled")
	return nil
}
