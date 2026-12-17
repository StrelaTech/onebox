// Package server exposes the service over a local WebSocket JSON-RPC endpoint.
package server

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"os"
	"runtime"
	"sync"
	"time"

	"github.com/gorilla/websocket"

	"onebox/core/internal/model"
	"onebox/core/internal/service"
)

const appVersion = "26.1.1"

type rpcRequest struct {
	ID     json.RawMessage `json:"id"`
	Method string          `json:"method"`
	Params json.RawMessage `json:"params"`
}

type rpcError struct {
	Code    int    `json:"code"`
	Message string `json:"message"`
}

type rpcResponse struct {
	ID     json.RawMessage `json:"id"`
	Result any             `json:"result,omitempty"`
	Error  *rpcError       `json:"error,omitempty"`
}

type eventMessage struct {
	Event string `json:"event"`
	Data  any    `json:"data"`
}

type client struct {
	conn *websocket.Conn
	mu   sync.Mutex
}

func (c *client) writeJSON(v any) error {
	c.mu.Lock()
	defer c.mu.Unlock()
	_ = c.conn.SetWriteDeadline(time.Now().Add(5 * time.Second))
	return c.conn.WriteJSON(v)
}

// Server is the RPC WebSocket server.
type Server struct {
	svc     *service.Service
	token   string
	upgrade websocket.Upgrader

	mu      sync.Mutex
	clients map[*client]struct{}
}

// New creates a server for the service.
func New(svc *service.Service) *Server {
	tokenBytes := make([]byte, 24)
	_, _ = rand.Read(tokenBytes)
	s := &Server{
		svc:     svc,
		token:   hex.EncodeToString(tokenBytes),
		clients: map[*client]struct{}{},
		upgrade: websocket.Upgrader{
			CheckOrigin: func(r *http.Request) bool { return true },
		},
	}
	svc.SetEmitter(func(event string, data any) {
		s.Broadcast(event, data)
	})
	return s
}

// Broadcast sends an event to all connected clients.
func (s *Server) Broadcast(event string, data any) {
	msg := eventMessage{Event: event, Data: data}
	s.mu.Lock()
	clients := make([]*client, 0, len(s.clients))
	for c := range s.clients {
		clients = append(clients, c)
	}
	s.mu.Unlock()
	for _, c := range clients {
		if err := c.writeJSON(msg); err != nil {
			c.conn.Close()
			s.removeClient(c)
		}
	}
}

func (s *Server) addClient(c *client) {
	s.mu.Lock()
	s.clients[c] = struct{}{}
	s.mu.Unlock()
}

func (s *Server) removeClient(c *client) {
	s.mu.Lock()
	delete(s.clients, c)
	s.mu.Unlock()
}

// Listen serves RPC on an ephemeral loopback port and prints the handshake line
// to stdout. Blocks until ctx is cancelled.
func (s *Server) Listen(ctx context.Context) error {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return err
	}
	port := ln.Addr().(*net.TCPAddr).Port
	handshake, _ := json.Marshal(map[string]any{
		"port":    port,
		"token":   s.token,
		"version": appVersion,
	})
	fmt.Fprintln(os.Stdout, string(handshake))
	os.Stdout.Sync()

	mux := http.NewServeMux()
	mux.HandleFunc("/ws", s.handleWS)
	httpSrv := &http.Server{Handler: mux}

	go func() {
		<-ctx.Done()
		_ = httpSrv.Close()
	}()

	// Push traffic counters once per second.
	go func() {
		t := time.NewTicker(time.Second)
		defer t.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-t.C:
				rx, tx := s.svc.Engine.Traffic()
				s.Broadcast("traffic", service.Traffic{Rx: rx, Tx: tx})
			}
		}
	}()

	err = httpSrv.Serve(ln)
	if err == http.ErrServerClosed {
		return nil
	}
	return err
}

func (s *Server) handleWS(w http.ResponseWriter, r *http.Request) {
	if r.URL.Query().Get("token") != s.token {
		http.Error(w, "unauthorized", http.StatusUnauthorized)
		return
	}
	conn, err := s.upgrade.Upgrade(w, r, nil)
	if err != nil {
		return
	}
	c := &client{conn: conn}
	s.addClient(c)
	defer func() {
		s.removeClient(c)
		conn.Close()
	}()
	for {
		_, data, err := conn.ReadMessage()
		if err != nil {
			return
		}
		var req rpcRequest
		if err := json.Unmarshal(data, &req); err != nil {
			_ = c.writeJSON(rpcResponse{ID: json.RawMessage("null"), Error: &rpcError{Code: -32700, Message: "parse error"}})
			continue
		}
		resp := s.dispatch(&req)
		if err := c.writeJSON(resp); err != nil {
			return
		}
	}
}

func (s *Server) dispatch(req *rpcRequest) rpcResponse {
	result, err := s.call(req.Method, req.Params)
	if err != nil {
		return rpcResponse{ID: req.ID, Error: &rpcError{Code: -32000, Message: err.Error()}}
	}
	return rpcResponse{ID: req.ID, Result: result}
}

func decodeParams(params json.RawMessage, dst any) error {
	if len(params) == 0 || string(params) == "null" {
		return nil
	}
	return json.Unmarshal(params, dst)
}

func (s *Server) call(method string, raw json.RawMessage) (any, error) {
	svc := s.svc
	switch method {
	case "app.info":
		dir, _ := os.Getwd()
		_ = dir
		return map[string]any{
			"version":     appVersion,
			"coreVersion": svc.Engine.Version(),
			"platform":    runtime.GOOS,
			"arch":        runtime.GOARCH,
			"dataDir":     svc.Store.Dir(),
		}, nil

	case "state.get":
		return svc.State(), nil

	case "settings.update":
		var p struct {
			Settings model.Settings `json:"settings"`
		}
		p.Settings = svc.Store.Settings()
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return svc.UpdateSettings(p.Settings), nil

	case "settings.reset":
		return svc.ResetSettings(), nil

	case "subscriptions.add":
		var p struct {
			Text string `json:"text"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return svc.AddText(p.Text), nil

	case "subscriptions.importShared":
		var p struct {
			Payload string `json:"payload"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return svc.ImportShared(p.Payload), nil

	case "subscriptions.refresh":
		var p struct {
			ID string `json:"id"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return svc.RefreshSubscription(p.ID), nil

	case "subscriptions.remove":
		var p struct {
			ID string `json:"id"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return map[string]any{"ok": svc.RemoveSubscription(p.ID)}, nil

	case "subscriptions.select":
		var p struct {
			ID string `json:"id"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return map[string]any{"ok": svc.SelectSubscription(p.ID)}, nil

	case "servers.select":
		var p struct {
			SubscriptionID string `json:"subscriptionId"`
			ServerID       string `json:"serverId"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return map[string]any{"ok": svc.SelectServer(p.SubscriptionID, p.ServerID)}, nil

	case "servers.remove":
		var p struct {
			SubscriptionID string `json:"subscriptionId"`
			ServerID       string `json:"serverId"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return map[string]any{"ok": svc.RemoveServer(p.SubscriptionID, p.ServerID)}, nil

	case "servers.editableJson":
		var p struct {
			SubscriptionID string `json:"subscriptionId"`
			ServerID       string `json:"serverId"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		js, err := svc.ServerEditableJSON(p.SubscriptionID, p.ServerID)
		if err != nil {
			return nil, err
		}
		return map[string]any{"json": js}, nil

	case "servers.updateJson":
		var p struct {
			SubscriptionID string `json:"subscriptionId"`
			ServerID       string `json:"serverId"`
			JSON           string `json:"json"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		srv, err := svc.UpdateServerJSON(p.SubscriptionID, p.ServerID, p.JSON)
		if err != nil {
			return nil, err
		}
		return map[string]any{"server": srv}, nil

	case "servers.share":
		return map[string]any{"payload": svc.ShareEncode()}, nil

	case "servers.export":
		return map[string]any{"json": svc.ExportJSON()}, nil

	case "ping.start":
		var p struct {
			SubscriptionID string `json:"subscriptionId"`
			ServerID       string `json:"serverId"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return map[string]any{"ok": svc.PingServer(p.SubscriptionID, p.ServerID)}, nil

	case "ping.all":
		var p struct {
			SubscriptionID string `json:"subscriptionId"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return map[string]any{"count": svc.PingAll(p.SubscriptionID)}, nil

	case "userConfig.update":
		var p struct {
			JSON string `json:"json"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		svc.SaveUserConfig(p.JSON)
		return map[string]any{"ok": true}, nil

	case "vpn.connect":
		if err := svc.Connect(); err != nil {
			return nil, err
		}
		return map[string]any{"ok": true, "status": svc.Engine.Status()}, nil

	case "vpn.disconnect":
		if err := svc.Disconnect(); err != nil {
			return nil, err
		}
		return map[string]any{"ok": true, "status": svc.Engine.Status()}, nil

	case "vpn.killSwitch":
		var p struct {
			Enabled bool `json:"enabled"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		if err := svc.SetKillSwitch(p.Enabled); err != nil {
			return nil, err
		}
		return map[string]any{"ok": true}, nil

	case "logs.tail":
		var p struct {
			LimitBytes int64 `json:"limitBytes"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return map[string]any{
			"text":    svc.Log.Tail(p.LimitBytes),
			"entries": svc.Log.TailEntries(p.LimitBytes),
		}, nil

	case "logs.clear":
		svc.Log.Clear()
		return map[string]any{"ok": true}, nil

	case "app.reset":
		svc.ResetAll()
		return map[string]any{"ok": true}, nil
	}
	return nil, fmt.Errorf("unknown method %q", method)
}
