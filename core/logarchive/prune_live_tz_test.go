package logarchive

import (
	"os"
	"testing"
	"time"
)

// C3 收尾（审计 P2-3）：PruneLive 的保留期按**本地日界**算（不是 UTC）。
// 本地 D 日结束后保留 13 h：D+1 本地 12:59 仍保留；本地 13:00 起（且日包存在）才清。
func TestPruneLiveWindowUsesLocalDayBoundary(t *testing.T) {
	loc := time.FixedZone("CST", 8*3600)
	l := newLayout(t)
	l.Location = loc

	// 本地 2026-12-07 的分卷（文件名按本地墙钟 20261207）
	p := writeLive(t, l, "zt-events", time.Date(2026, 12, 7, 10, 0, 0, 0, loc),
		"2026-12-07 02:00:00Z [info] a")
	if err := os.MkdirAll(l.ArchiveDir, 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(ArchivePath(l, time.Date(2026, 12, 7, 0, 0, 0, 0, loc)), []byte("fake"), 0o644); err != nil {
		t.Fatal(err)
	}

	// 本地 12-08 12:59（UTC 04:59）：必须保留。
	removed, err := PruneLive(l, time.Date(2026, 12, 8, 4, 59, 0, 0, time.UTC))
	if err != nil {
		t.Fatal(err)
	}
	if len(removed) != 0 {
		t.Fatalf("removed too early at local 12:59: %v", removed)
	}
	if _, err := os.Stat(p); err != nil {
		t.Fatalf("live segment gone before local 13:00: %v", err)
	}

	// 本地 12-08 13:00（UTC 05:00）：到点清掉。
	removed, err = PruneLive(l, time.Date(2026, 12, 8, 5, 0, 0, 0, time.UTC))
	if err != nil {
		t.Fatal(err)
	}
	if len(removed) != 1 || removed[0] != "2026-12-07" {
		t.Fatalf("removed = %v, want [2026-12-07]", removed)
	}
	if _, err := os.Stat(p); !os.IsNotExist(err) {
		t.Fatalf("live segment should be gone after local 13:00: %v", err)
	}
}
