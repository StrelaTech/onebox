// Package rpc implements the JSON-RPC method dispatcher over the service.
package rpc

import (
	"encoding/json"
	"fmt"
	"runtime"

	"onebox/core/internal/model"
	"onebox/core/internal/service"
)

const AppVersion = service.AppVersion

// Dispatcher maps RPC method names to service operations.
type Dispatcher struct {
	svc *service.Service
}

// New creates a dispatcher for svc.
func New(svc *service.Service) *Dispatcher {
	return &Dispatcher{svc: svc}
}

// Call invokes method with raw JSON params and returns the result.
func (d *Dispatcher) Call(method string, raw json.RawMessage) (any, error) {
	svc := d.svc
	switch method {
	case "app.info":
		return map[string]any{
			"version":     AppVersion,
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

	case "subscriptions.reorder":
		var p struct {
			IDs []string `json:"ids"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return map[string]any{"ok": svc.ReorderSubscriptions(p.IDs)}, nil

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

	case "ping.providers":
		var p struct {
			SubscriptionID string `json:"subscriptionId"`
		}
		if err := decodeParams(raw, &p); err != nil {
			return nil, err
		}
		return map[string]any{"count": svc.PingProviders(p.SubscriptionID)}, nil

	case "servers.autoSelect":
		return map[string]any{"ok": svc.AutoSelectBest()}, nil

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

	case "geoip.refresh":
		if err := svc.RefreshGeoIP(); err != nil {
			return nil, err
		}
		return map[string]any{"ok": true}, nil

	case "geosite.refresh":
		if err := svc.RefreshGeoSite(); err != nil {
			return nil, err
		}
		return map[string]any{"ok": true}, nil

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

func decodeParams(params json.RawMessage, dst any) error {
	if len(params) == 0 || string(params) == "null" {
		return nil
	}
	return json.Unmarshal(params, dst)
}
