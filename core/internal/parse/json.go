package parse

import (
	"strconv"
	"strings"

	"onebox/core/internal/model"
)

// JSONConfig is one xray-core JSON config extracted by ImportDetector.
type JSONConfig struct {
	JSON string  `json:"json"`
	Name *string `json:"name,omitempty"`
}

// ImportContent is the detected content: either servers or xray JSON configs.
type ImportContent struct {
	Servers []model.Server
	Configs []JSONConfig
}

// ParseServerJSON parses a flat application server object.
func ParseServerJSON(obj map[string]any) *model.Server {
	if obj == nil {
		return nil
	}
	protocol := parseProtocolName(str(obj, "protocol"))
	address := strings.TrimSpace(str(obj, "address"))
	if address == "" {
		if protocol.IsDirect() {
			address = "direct"
		} else {
			return nil
		}
	}
	port, _ := strconv.Atoi(strings.TrimSpace(str(obj, "port")))
	if !protocol.IsDirect() && (port < 1 || port > 65535) {
		return nil
	}
	id := strings.TrimSpace(str(obj, "id"))
	if id == "" {
		id = model.NewID()
	}
	name := strings.TrimSpace(str(obj, "name"))
	if name == "" {
		if protocol.IsDirect() {
			name = "Freedom"
		} else {
			name = address + ":" + strconv.Itoa(port)
		}
	}
	network := str(obj, "network")
	if network == "" {
		network = "tcp"
	}
	security := str(obj, "security")
	if security == "" {
		security = "none"
	}
	s := model.Server{
		ID: id, Name: name, Protocol: protocol, Address: address, Port: port,
		Credential: str(obj, "credential"), Extra: str(obj, "extra"),
		Network: network, Security: security, SNI: str(obj, "sni"),
		ALPN: str(obj, "alpn"), Fingerprint: str(obj, "fingerprint"),
		PublicKey: str(obj, "publicKey"), ShortID: str(obj, "shortId"),
		SpiderX: str(obj, "spiderX"), Path: str(obj, "path"), Host: str(obj, "host"),
		ServiceName: str(obj, "serviceName"), ObfsPassword: str(obj, "obfsPassword"),
		AllowInsecure: boolVal(obj, "allowInsecure", false),
		RawURL:        str(obj, "rawUrl"), JSON: str(obj, "json"), Flag: str(obj, "flag"),
	}
	s = s.WithExtractedFlag()
	return &s
}
