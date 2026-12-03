package zerotier

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

// File names inside the app home dir (constant.Path.HomeDir() on Android).
const (
	ConfigFileName   = "zerotier.json"
	IdentityFileName = "zerotier-identity.secret"

	// DefaultPort is the default ZeroTier wire UDP port.
	//
	// 9994 (not 9993) matches the official ZeroTier Android client, which
	// deliberately uses 9994 so it does not collide with a second ZeroTier
	// instance on the same device (desktop daemons bind 9993). Choosing the
	// same default as the official Android client also means our port is
	// already battle-tested against the same NAT/firewall patterns.
	//
	// IMPORTANT: the port is an invariant. A bind failure must NEVER fall
	// back to a random port (P0-1): silently changing the endpoint breaks
	// every peer's learned path and leaves the node unreachable (observed
	// 2026-08-19: i3 saw the node as RELAY -1 after a random-port fallback).
	DefaultPort = 9994
)

// Config is the content of <homeDir>/zerotier.json.
//
//	{
//	  "network-id": "b6079f73c6c0eb31",
//	  "port": 0
//	}
//
// port is the local UDP port for ZeroTier wire traffic. A value of 0 uses the
// default port 9994. A non-zero value is bound exactly; a bind failure is an
// engine start error and never falls back to an ephemeral port.
type Config struct {
	NetworkID string `json:"network-id"`
	Port      int    `json:"port,omitempty"`

	// Enable 是「组网启用」偏好：false = 下次启动 VPN 时不建引擎，但**保留
	// network-id**（用户明确不接受「关掉 = 清空 ID」）。nil = 旧配置没有这个
	// 字段，按启用处理（与 0.9.43 及以前的行为一致）。
	Enable *bool `json:"enabled,omitempty"`
}

// LoadConfig reads <homeDir>/zerotier.json. A missing file means ZeroTier is
// disabled: (nil, nil). Parse/IO errors are returned so the caller can
// fall back to the plain mihomo pump.
func LoadConfig(homeDir string) (*Config, error) {
	if homeDir == "" {
		return nil, nil
	}
	p := filepath.Join(homeDir, ConfigFileName)
	data, err := os.ReadFile(p)
	if err != nil {
		if os.IsNotExist(err) {
			return nil, nil
		}
		return nil, err
	}
	cfg := &Config{}
	if err := json.Unmarshal(data, cfg); err != nil {
		return nil, err
	}
	cfg.NetworkID = strings.TrimSpace(cfg.NetworkID)
	return cfg, nil
}

// Enabled reports whether ZeroTier should be started: a network-id must exist
// and the user must not have turned the exit off.
func (c *Config) Enabled() bool {
	return c != nil && c.NetworkID != "" && (c.Enable == nil || *c.Enable)
}

// SetZeroTierConfig 局部更新 <homeDir>/zerotier.json（#A1/#A2）。
//
// 两个字段各自可空：networkID == nil 不动 ID；enabled == nil 不动偏好。
// 用 map 读-改-写而不是结构体整体覆盖，目的是**不冲掉另一个字段**：
//   - 关掉组网不能把 network-id 清掉（用户不接受丢 ID）；
//   - 改 ID 不能把「已停用」偏好悄悄改回启用。
//
// 未知字段原样保留。改动在下一次启动 VPN 时生效（core 只在 TUN 启动时读）。
func SetZeroTierConfig(homeDir string, networkID *string, enabled *bool) error {
	if homeDir == "" {
		return errors.New("zerotier: empty home dir")
	}
	p := filepath.Join(homeDir, ConfigFileName)
	raw := map[string]any{}
	if data, err := os.ReadFile(p); err == nil {
		if err := json.Unmarshal(data, &raw); err != nil {
			return err
		}
	} else if !os.IsNotExist(err) {
		return err
	}
	if networkID != nil {
		nwid := strings.TrimSpace(*networkID)
		if nwid != "" {
			if _, err := ParseNWID(nwid); err != nil {
				return err
			}
		}
		raw["network-id"] = nwid
	}
	if enabled != nil {
		raw["enabled"] = *enabled
	}
	out, err := json.MarshalIndent(raw, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(p, append(out, '\n'), 0o600)
}

// ParseNWID converts a 16-hex-digit network ID (with or without 0x prefix).
func ParseNWID(s string) (uint64, error) {
	s = strings.TrimPrefix(strings.TrimSpace(s), "0x")
	if len(s) != 16 {
		return 0, errors.New("zerotier: network-id must be 16 hex digits")
	}
	v, err := strconv.ParseUint(s, 16, 64)
	if err != nil {
		return 0, err
	}
	if v == 0 {
		return 0, errors.New("zerotier: network-id cannot be zero")
	}
	return v, nil
}
