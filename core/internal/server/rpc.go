package server

import (
	"encoding/json"
	"fmt"
	"os"
	"runtime"

	"onebox/core/internal/model"
)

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
