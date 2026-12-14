package tun

import (
	"encoding/json"
	"testing"
	"time"
)

// D5 交叉核验（C3）：d=5 记录必须同时带「真值」与「日志分类」两类字段，
// 且键名与 FORMAT.md §6.4 一致；分类计数在快照缺失时也能带出（口径独立）。
func TestD5DigestKeysAndTruthVsClassified(t *testing.T) {
	now := time.Date(2026, 12, 12, 5, 6, 7, 0, time.UTC)
	d := MihomoDigest{WindowMs: 300000, Conns: 4, NewConns: 2, UpTotal: 10, DownTotal: 20, MemMB: 7, DialErr: 3, DnsErr: 1}
	b, err := d.JSON(now, mihomoDigestReason)
	if err != nil {
		t.Fatalf("JSON: %v", err)
	}
	var rec map[string]any
	if err := json.Unmarshal(b, &rec); err != nil {
		t.Fatalf("unmarshal: %v (%s)", err, b)
	}
	for _, k := range []string{"t", "reason", "d", "windowMs", "conns", "newConns", "upTotal", "downTotal", "memMB", "dialErr", "dnsErr"} {
		if _, ok := rec[k]; !ok {
			t.Errorf("D5 JSON key %q missing: %s", k, b)
		}
	}
	if rec["d"] != float64(5) || rec["reason"] != mihomoDigestReason || rec["t"] != "2026-12-12T05:06:07.000Z" {
		t.Fatalf("envelope = %v", rec)
	}

	// 真值（conns/流量/内存）来自 snapshot；分类计数（dialErr/dnsErr）来自日志行。
	// snapshot 缺失（mihomo 未初始化）时真值为 0，但分类计数仍必须原样保留。
	z := buildMihomoDigest(nil, 5*time.Minute, 3, 1, now)
	if z.Conns != 0 || z.NewConns != 0 || z.UpTotal != 0 || z.DownTotal != 0 || z.MemMB != 0 {
		t.Fatalf("nil snapshot truth fields should be zero: %+v", z)
	}
	if z.DialErr != 3 || z.DnsErr != 1 || z.WindowMs != 300000 {
		t.Fatalf("classified counters must not depend on snapshot: %+v", z)
	}
}
