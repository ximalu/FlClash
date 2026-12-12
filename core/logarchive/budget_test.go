package logarchive

import (
	"os"
	"path/filepath"
	"testing"
	"time"
)

func writeArchive(t *testing.T, l Layout, day string, size int) string {
	t.Helper()
	if err := os.MkdirAll(l.ArchiveDir, 0o750); err != nil {
		t.Fatal(err)
	}
	p := filepath.Join(l.ArchiveDir, day+".log.gz")
	if err := os.WriteFile(p, make([]byte, size), 0o640); err != nil {
		t.Fatal(err)
	}
	return p
}

// 只按容量淘汰：从最旧开始删，降到 90% 以下即停。
func TestPruneToBudgetEvictsOldestFirst(t *testing.T) {
	l := newLayout(t)
	writeArchive(t, l, "2026-12-01", 300)
	writeArchive(t, l, "2026-12-02", 300)
	writeArchive(t, l, "2026-12-03", 300)
	writeArchive(t, l, "2026-12-04", 300)

	// 预算 1000 → 目标 900；总量 1200 → 删一天（300）后 900，应停。
	ev, err := PruneToBudget(l, 1000)
	if err != nil {
		t.Fatal(err)
	}
	if len(ev) != 1 || ev[0].Day != "2026-12-01" || ev[0].Reason != "size" {
		t.Fatalf("unexpected evictions: %+v", ev)
	}
	if _, err := os.Stat(filepath.Join(l.ArchiveDir, "2026-12-02.log.gz")); err != nil {
		t.Fatalf("second oldest should survive: %v", err)
	}
}

// 时间不触发删除：即使很旧，只要没超预算就保留。
func TestPruneToBudgetIgnoresAge(t *testing.T) {
	l := newLayout(t)
	writeArchive(t, l, "2025-01-01", 100)
	ev, err := PruneToBudget(l, 1000)
	if err != nil {
		t.Fatal(err)
	}
	if len(ev) != 0 {
		t.Fatalf("age must not trigger eviction: %+v", ev)
	}
}

// 预算为 0 = 未配置 = 不淘汰。
func TestPruneToBudgetDisabled(t *testing.T) {
	l := newLayout(t)
	writeArchive(t, l, "2025-01-01", 100)
	ev, err := PruneToBudget(l, 0)
	if err != nil {
		t.Fatal(err)
	}
	if len(ev) != 0 {
		t.Fatalf("budget 0 should disable eviction: %+v", ev)
	}
}

// Usage 分 live / archive 报数。
func TestUsageReportsBoth(t *testing.T) {
	l := newLayout(t)
	writeArchive(t, l, "2026-12-01", 200)
	d := time.Date(2026, 12, 2, 0, 0, 0, 0, time.UTC)
	writeLive(t, l, "zt-events", d, "2026-12-02 00:00:01Z [ZT] run start")
	live, archive, err := Usage(l)
	if err != nil {
		t.Fatal(err)
	}
	if archive != 200 || live == 0 {
		t.Fatalf("unexpected usage live=%d archive=%d", live, archive)
	}
}
