//go:build cgo

package zerotier

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
)

func writeZTConfig(t *testing.T, home, body string) {
	t.Helper()
	if err := os.MkdirAll(home, 0o700); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(home, ConfigFileName), []byte(body), 0o600); err != nil {
		t.Fatal(err)
	}
}

// A1/A2：enabled 与 network-id 是两个独立字段，互不覆盖。
func TestEnabledDefaultsAndPrefs(t *testing.T) {
	home := t.TempDir()

	// 1) 旧文件只有 ID → 按启用处理（与 0.9.43 及以前一致）。
	writeZTConfig(t, home, `{"network-id":"b6079f73c6c0eb31"}`)
	cfg, err := LoadConfig(home)
	if err != nil || cfg == nil {
		t.Fatalf("load: %v", err)
	}
	if !cfg.Enabled() {
		t.Fatal("id only should be enabled")
	}

	// 2) 显式停用 → 不启用，但 ID 还在。
	off := false
	if err := SetZeroTierConfig(home, nil, &off); err != nil {
		t.Fatal(err)
	}
	cfg, _ = LoadConfig(home)
	if cfg.Enabled() {
		t.Fatal("explicit disabled should not be enabled")
	}
	if cfg.NetworkID != "b6079f73c6c0eb31" {
		t.Fatalf("id lost on disable: %q", cfg.NetworkID)
	}

	// 3) 改 ID 不能把「已停用」冲成启用。
	newID := "1122334455667788"
	if err := SetZeroTierConfig(home, &newID, nil); err != nil {
		t.Fatal(err)
	}
	cfg, _ = LoadConfig(home)
	if cfg.Enabled() {
		t.Fatal("changing id must not re-enable")
	}
	if cfg.NetworkID != newID {
		t.Fatalf("id = %q, want %q", cfg.NetworkID, newID)
	}

	// 4) 清空 ID → 不启用。
	empty := ""
	if err := SetZeroTierConfig(home, &empty, nil); err != nil {
		t.Fatal(err)
	}
	cfg, _ = LoadConfig(home)
	if cfg.Enabled() {
		t.Fatal("empty id should not be enabled")
	}

	// 5) 非法 ID 拒绝写入。
	bad := "xyz"
	if err := SetZeroTierConfig(home, &bad, nil); err == nil {
		t.Fatal("invalid id accepted")
	}
}

// 只改一个字段时，另一个字段与未知字段都必须原样保留。
func TestSetZeroTierConfigPreservesOtherFields(t *testing.T) {
	home := t.TempDir()
	writeZTConfig(t, home, `{"network-id":"b6079f73c6c0eb31","port":19999,"custom":"keep"}`)

	off := false
	if err := SetZeroTierConfig(home, nil, &off); err != nil {
		t.Fatal(err)
	}
	cfg, _ := LoadConfig(home)
	if cfg.Port != 19999 {
		t.Fatalf("port lost: %d", cfg.Port)
	}
	data, err := os.ReadFile(filepath.Join(home, ConfigFileName))
	if err != nil {
		t.Fatal(err)
	}
	var raw map[string]any
	if err := json.Unmarshal(data, &raw); err != nil {
		t.Fatal(err)
	}
	if raw["custom"] != "keep" {
		t.Fatalf("unknown field lost: %v", raw)
	}
	if raw["enabled"] != false {
		t.Fatalf("enabled = %v, want false", raw["enabled"])
	}
}
