package zerotier

import (
	"os"
	"path/filepath"
	"testing"
	"time"

	"core/logarchive"
)

func mustWriteFile(t *testing.T, p, body string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(p, []byte(body), 0o644); err != nil {
		t.Fatal(err)
	}
}

// 自动归档：只封存**已经结束的自然日**，重复调用幂等。
func TestArchiveDaysBuildsClosedDayAndIsIdempotent(t *testing.T) {
	home := t.TempDir()
	live := filepath.Join(home, "logs", "live")
	mustWriteFile(t, filepath.Join(live, "zt-events-20261207-0.log"), "2026-12-07 01:00:00 [ZT] a\n")
	mustWriteFile(t, filepath.Join(live, "zt-events-20261208-1.log"), "2026-12-08 13:00:00 [ZT] today\n")

	now := time.Date(2026, 12, 9, 0, 5, 0, 0, time.UTC)
	rep := archiveDaysAt(home, "0.9.45", "android 15", now)
	if rep.Failed != "" {
		t.Fatalf("failed: %s", rep.Failed)
	}
	if len(rep.Built) != 2 {
		t.Fatalf("built = %+v, want 12-07 and 12-08", rep.Built)
	}
	for _, d := range []string{"2026-12-07", "2026-12-08"} {
		p := filepath.Join(home, "logs", "archive", d+".log.gz")
		if st, err := os.Stat(p); err != nil || st.Size() == 0 {
			t.Fatalf("archive %s missing: %v", d, err)
		}
	}

	// 第二次：已有日包 → 不再重建；已归档的 live 被清（12-08 需等 D+1 13:00）。
	rep2 := archiveDaysAt(home, "0.9.45", "android 15", now)
	if len(rep2.Built) != 0 {
		t.Fatalf("second run rebuilt %+v (must be idempotent)", rep2.Built)
	}
}

// 归档失败：分卷与旧归档全部保留（不能为了目录整洁牺牲证据）。
func TestArchiveDaysFailureKeepsEvidence(t *testing.T) {
	home := t.TempDir()
	live := filepath.Join(home, "logs", "live")
	seg := filepath.Join(live, "zt-events-20261207-0.log")
	mustWriteFile(t, seg, "2026-12-07 01:00:00 [ZT] a\n")
	arch := filepath.Join(home, "logs", "archive")
	if err := os.MkdirAll(arch, 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.Chmod(arch, 0o500); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = os.Chmod(arch, 0o755) })

	rep := archiveDaysAt(home, "0.9.45", "android 15", time.Date(2026, 12, 9, 0, 5, 0, 0, time.UTC))
	if rep.Failed == "" {
		t.Fatal("expected failure with read-only archive dir")
	}
	if _, err := os.Stat(seg); err != nil {
		t.Fatal("live segment must survive a failed archive run")
	}
}

var _ = logarchive.Layout{}
