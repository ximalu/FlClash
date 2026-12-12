package zerotier

import (
	"os"
	"path/filepath"
	"testing"
)

func TestSetLogBudgetClamps(t *testing.T) {
	t.Cleanup(func() { SetLogBudget(0) })
	if got := SetLogBudget(0); got != LogBudgetDefault {
		t.Fatalf("0 -> %d, want default %d", got, LogBudgetDefault)
	}
	if got := SetLogBudget(1); got != LogBudgetMin {
		t.Fatalf("1 -> %d, want min %d", got, LogBudgetMin)
	}
	if got := SetLogBudget(1 << 40); got != LogBudgetMax {
		t.Fatalf("huge -> %d, want max %d", got, LogBudgetMax)
	}
	if got := SetLogBudget(128 << 20); got != 128<<20 {
		t.Fatalf("128MiB -> %d", got)
	}
	if LogBudget() != 128<<20 {
		t.Fatalf("LogBudget() = %d", LogBudget())
	}
}

func TestLogStatsEmptyHome(t *testing.T) {
	home := t.TempDir()
	rep := LogStats(home)
	if rep.LiveBytes != 0 || rep.ArchiveBytes != 0 || rep.Archives != 0 || rep.Exceeded {
		t.Fatalf("empty home stats = %+v", rep)
	}
	if rep.LimitBytes != LogBudget() {
		t.Fatalf("limit = %d, budget = %d", rep.LimitBytes, LogBudget())
	}
}

func TestLogStatsCountsArchives(t *testing.T) {
	home := t.TempDir()
	dir := filepath.Join(home, "logs", "archive")
	if err := os.MkdirAll(dir, 0o755); err != nil {
		t.Fatal(err)
	}
	for _, day := range []string{"2026-12-10.log.gz", "2026-12-11.log.gz"} {
		if err := os.WriteFile(filepath.Join(dir, day), []byte("x"), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	// live 也放一份：覆盖天数只数日包，不数 live。
	live := filepath.Join(home, "logs", "live")
	if err := os.MkdirAll(live, 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(live, "zt-events-20261212-0.log"), []byte("abc"), 0o644); err != nil {
		t.Fatal(err)
	}
	rep := LogStats(home)
	if rep.Archives != 2 || rep.OldestDay != "2026-12-10" || rep.NewestDay != "2026-12-11" {
		t.Fatalf("archives = %+v", rep)
	}
	if rep.ArchiveBytes != 2 || rep.LiveBytes != 3 {
		t.Fatalf("bytes = live %d archive %d", rep.LiveBytes, rep.ArchiveBytes)
	}
}
