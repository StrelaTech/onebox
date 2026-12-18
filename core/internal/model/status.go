package model

// VPN status types.
const (
	StatusStopped  = "stopped"
	StatusStarting = "starting"
	StatusRunning  = "running"
	StatusError    = "error"
)

// Ping result states.
const (
	PingInProgress = "in_progress"
	PingOK         = "ok"
	PingFailed     = "failed"
)

// PingState is one server's latency probe state.
type PingState struct {
	State  string `json:"state"`
	Millis int64  `json:"millis,omitempty"`
	Reason string `json:"reason,omitempty"`
}

// VpnStatus is the core state exposed to the UI.
type VpnStatus struct {
	State   string `json:"state"`
	Message string `json:"message,omitempty"`
}

// Import result reasons.
const (
	ReasonInsecureURL  = "INSECURE_URL"
	ReasonInvalidURL   = "INVALID_URL"
	ReasonNetwork      = "NETWORK"
	ReasonEmptyContent = "EMPTY_CONTENT"
	ReasonUnrecognized = "UNRECOGNIZED_CONTENT"
	ReasonNoNewServers = "NO_NEW_SERVERS"
)

// ImportResult is returned by import operations.
type ImportResult struct {
	OK           bool          `json:"ok"`
	Reason       string        `json:"reason,omitempty"`
	Subscription *Subscription `json:"subscription,omitempty"`
	Created      bool          `json:"created,omitempty"`
	ServersCount int           `json:"serversCount,omitempty"`
	ServersAdded int           `json:"serversAdded,omitempty"`
}

func clamp(v, lo, hi int) int {
	if v < lo {
		return lo
	}
	if v > hi {
		return hi
	}
	return v
}
