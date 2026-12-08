package zerotier

import (
	"os"
	"path/filepath"
	"testing"
)

func mustWrite(t *testing.T, p string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(p, []byte("x\n"), 0o644); err != nil {
		t.Fatal(err)
	}
}

// 删除必须覆盖三套存储：live / archive / export（含 .tmp 临时文件）。
func TestWipeLogDirsRemovesEveryStore(t *testing.T) {
	home := t.TempDir()
	mustWrite(t, filepath.Join(home, "logs", "live", "zt-events-20261208-0.log"))
	mustWrite(t, filepath.Join(home, "logs", "live", "zt-events-20261208-0.log.1"))
	mustWrite(t, filepath.Join(home, "logs", "live", "zt-datapath-20261208-1.log"))
	mustWrite(t, filepath.Join(home, "logs", "archive", "2026-12-07.log.gz"))
	mustWrite(t, filepath.Join(home, "logs", "export", "FlClashTier_20261208_1200.log.gz"))
	mustWrite(t, filepath.Join(home, "logs", "export", ".FlClashTier_20261208_1300.log"))

	live, archive, exported := wipeLogDirs(home)
	if live != 3 || archive != 1 || exported != 2 {
		t.Fatalf("counts = live %d / archive %d / export %d, want 3/1/2", live, archive, exported)
	}
	for _, dir := range []string{"live", "archive", "export"} {
		entries, err := os.ReadDir(filepath.Join(home, "logs", dir))
		if err != nil {
			t.Fatalf("dir %s should still exist: %v", dir, err)
		}
		if len(entries) != 0 {
			t.Fatalf("dir %s still has %d entries", dir, len(entries))
		}
	}
}

func TestWipeLogDirsMissingDirsIsNoop(t *testing.T) {
	home := t.TempDir()
	live, archive, exported := wipeLogDirs(home)
	if live+archive+exported != 0 {
		t.Fatalf("want 0/0/0, got %d/%d/%d", live, archive, exported)
	}
}

// 空 home 不做任何事（避免拿空路径误删）。
func TestWipeLogsEmptyHomeIsNoop(t *testing.T) {
	res := WipeLogs("")
	if res.PipeClosed || res.LiveFiles != 0 || res.ArchiveFiles != 0 || res.ExportFiles != 0 {
		t.Fatalf("result = %+v, want zero", res)
	}
}
