package tun

import (
	"encoding/json"
	"testing"
	"time"

	"github.com/metacubex/mihomo/tunnel/statistic"
)

func TestClassifyMihomoLogLine(t *testing.T) {
	cases := []struct {
		line string
		dial bool
		dns  bool
	}{
		{"[TCP] dial Proxy (match DomainSuffix/google.com) 127.0.0.1:1234 --> www.google.com:443 error: dial tcp: lookup www.google.com: no such host", true, true},
		{"[TCP] dial DIRECT 127.0.0.1:1 --> 1.2.3.4:443 error: i/o timeout", true, false},
		{"[TCP] connected: www.baidu.com:443", false, false},
		{"[UDP] dial Proxy --> 8.8.8.8:53 error: server misbehaving", true, true},
		{"[TCP] dial Proxy --> x error", false, false},
	}
	for _, c := range cases {
		dial, dns := classifyMihomoLogLine(c.line)
		if dial != c.dial || dns != c.dns {
			t.Fatalf("classify(%.40q) = (%v,%v), want (%v,%v)", c.line, dial, dns, c.dial, c.dns)
		}
	}
}

func TestBuildMihomoDigest(t *testing.T) {
	now := time.Date(2026, 12, 12, 5, 0, 0, 0, time.UTC)
	snap := &statistic.Snapshot{
		UploadTotal:   4096,
		DownloadTotal: 8192,
		Memory:        3 * 1024 * 1024,
		Connections: []*statistic.TrackerInfo{
			{Start: now.Add(-2 * time.Minute)},  // 本窗新建
			{Start: now.Add(-30 * time.Minute)}, // 老连接
		},
	}
	d := buildMihomoDigest(snap, 5*time.Minute, 3, 1, now)
	if d.Conns != 2 || d.NewConns != 1 {
		t.Fatalf("conns=%d newConns=%d", d.Conns, d.NewConns)
	}
	if d.UpTotal != 4096 || d.DownTotal != 8192 || d.MemMB != 3 {
		t.Fatalf("totals = %+v", d)
	}
	if d.DialErr != 3 || d.DnsErr != 1 || d.WindowMs != 300000 {
		t.Fatalf("window = %+v", d)
	}
	// nil 快照（mihomo 未初始化）不能除零也不能崩，只是全零。
	if z := buildMihomoDigest(nil, time.Minute, 0, 0, now); z.Conns != 0 || z.WindowMs != 60000 {
		t.Fatalf("nil snapshot = %+v", z)
	}
}

func TestMihomoDigestJSON(t *testing.T) {
	now := time.Date(2026, 12, 12, 5, 6, 7, 0, time.UTC)
	d := MihomoDigest{WindowMs: 300000, Conns: 4, NewConns: 2, UpTotal: 10, DownTotal: 20, MemMB: 7, DialErr: 1, DnsErr: 1}
	b, err := d.JSON(now, "mihomo")
	if err != nil {
		t.Fatalf("JSON: %v", err)
	}
	var rec map[string]any
	if err := json.Unmarshal(b, &rec); err != nil {
		t.Fatalf("unmarshal: %v (%s)", err, b)
	}
	if rec["d"] != float64(5) || rec["reason"] != "mihomo" || rec["t"] != "2026-12-12T05:06:07.000Z" {
		t.Fatalf("envelope = %v", rec)
	}
	if rec["conns"] != float64(4) || rec["newConns"] != float64(2) || rec["memMB"] != float64(7) {
		t.Fatalf("payload = %v", rec)
	}
}
