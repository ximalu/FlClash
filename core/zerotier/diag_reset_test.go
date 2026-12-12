//go:build cgo

package zerotier

import (
	"os"
	"path/filepath"
	"testing"
)

// #82：导出成功后 diag 也要清（当前 + .1），否则每次增量导出都重传几 MB。
func TestResetDiagLogTruncatesCurrentAndRemovesRotated(t *testing.T) {
	home := t.TempDir()
	diagSetHome(home)
	defer diagSetHome("")

	dir := filepath.Join(home, "logs")
	if err := os.MkdirAll(dir, 0o755); err != nil {
		t.Fatal(err)
	}
	cur := filepath.Join(dir, diagFileName)
	if err := os.WriteFile(cur, []byte("{\"t\":\"old\"}\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(cur+".1", []byte("older\n"), 0o644); err != nil {
		t.Fatal(err)
	}

	if !ResetDiagLog() {
		t.Fatal("ResetDiagLog returned false")
	}
	st, err := os.Stat(cur)
	if err != nil {
		t.Fatalf("current file gone: %v", err)
	}
	if st.Size() != 0 {
		t.Fatalf("current size = %d, want 0", st.Size())
	}
	if _, err := os.Stat(cur + ".1"); !os.IsNotExist(err) {
		t.Fatal("rotated file still exists")
	}

	// 清空后必须还能继续写：不能把文件句柄或路径留在"已关闭"状态。
	// 用 diagAppend 验证：goroutine dump 仍走这条旧文件；DiagSnapshot 在格式 v2
	// 迁移后只写新管线（logs/live/zt-diag-*.log），不再碰这里。
	diagAppend([]byte(`{"t":"after-reset"}` + "\n"))
	st, err = os.Stat(cur)
	if err != nil {
		t.Fatalf("stat after snapshot: %v", err)
	}
	if st.Size() == 0 {
		t.Fatal("snapshot after reset was not written")
	}
}

func TestResetDiagLogWithoutHomeIsNoop(t *testing.T) {
	diagSetHome("")
	if ResetDiagLog() {
		t.Fatal("ResetDiagLog should return false without a home dir")
	}
}
