// Package model contains the data types shared by the OneBox core service.
package model

import (
	"crypto/rand"
	"fmt"
)

// Protocol is a proxy protocol understood by the xray-core builder.
type Protocol string

const (
	ProtocolVLESS       Protocol = "VLESS"
	ProtocolVMess       Protocol = "VMESS"
	ProtocolTrojan      Protocol = "TROJAN"
	ProtocolShadowsocks Protocol = "SHADOWSOCKS"
	ProtocolSOCKS       Protocol = "SOCKS"
	ProtocolHysteria2   Protocol = "HYSTERIA2"
	ProtocolFreedom     Protocol = "FREEDOM"
	ProtocolUnknown     Protocol = "UNKNOWN"
)

func (p Protocol) DisplayName() string {
	switch p {
	case ProtocolVLESS:
		return "VLESS"
	case ProtocolVMess:
		return "VMess"
	case ProtocolTrojan:
		return "Trojan"
	case ProtocolShadowsocks:
		return "Shadowsocks"
	case ProtocolSOCKS:
		return "SOCKS"
	case ProtocolHysteria2:
		return "Hysteria2"
	case ProtocolFreedom:
		return "Freedom"
	default:
		return "?"
	}
}

func (p Protocol) IsDirect() bool { return p == ProtocolFreedom }

// NewID returns a random RFC 4122 version 4 UUID.
func NewID() string {
	var b [16]byte
	if _, err := rand.Read(b[:]); err != nil {
		// crypto/rand failing is practically impossible; keep the app usable.
		return "00000000-0000-4000-8000-000000000000"
	}
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	return fmt.Sprintf("%08x-%04x-%04x-%04x-%012x", b[0:4], b[4:6], b[6:8], b[8:10], b[10:16])
}
