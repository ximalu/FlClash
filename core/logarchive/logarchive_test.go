package logarchive

import (
	"compress/gzip"
	"io"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func newLayout(t *testing.T) Layout {
	t.Helper()
	root := t.TempDir()
	return Layout{
		LiveDir:    filepath.Join(root, "live"),
		ArchiveDir: filepath.Join(root, "archive"),
		Location:   time.UTC,
	}
}

func day(y int, m time.Month, d, h int) time.Time {
	return time.Date(y, m, d, h, 0, 0, 0, time.UTC)
}

func writeLive(t *testing.T, l Layout, stream string, at time.Time, lines ...string) string {
	t.Helper()
	p := LivePath(l, stream, at)
	if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
		t.Fatal(err)
	}
	body := strings.Join(lines, "\n")
	if body != "" {
		body += "\n"
	}
	if err := os.WriteFile(p, []byte(body), 0o644); err != nil {
		t.Fatal(err)
	}
	return p
}

func readGz(t *testing.T, p string) string {
	t.Helper()
	f, err := os.Open(p)
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()
	zr, err := gzip.NewReader(f)
	if err != nil {
		t.Fatal(err)
	}
	defer zr.Close()
	b, err := io.ReadAll(zr)
	if err != nil {
		t.Fatal(err)
	}
	return string(b)
}

func TestBuildDayCreatesArchive(t *testing.T) {
	l := newLayout(t)
	writeLive(t, l, "zt-events", day(2026, 12, 7, 1),
		"2026-12-07 01:00:00 [info] a", "2026-12-07 01:00:05 [info] b")
	writeLive(t, l, "zt-datapath", day(2026, 12, 7, 13),
		"2026-12-07 13:00:00 [ZT] x", "2026-12-07 13:00:10 [ZT] y", "2026-12-07 13:00:20 [ZT] z")

	h := Header{AppVersion: "0.9.44", BuildID: "abc1234", PackageName: "com.flclashtier", Platform: "android test", LogFormat: 3, Verbosity: "brief", RunID: 7}
	r, err := BuildDay(l, day(2026, 12, 7, 23), h, day(2026, 12, 8, 0), false)
	if err != nil {
		t.Fatal(err)
	}
	if !r.Created || r.Lines != 5 {
		t.Fatalf("result = %+v, want Created lines=5", r)
	}
	if r.Coverage != [2]string{"2026-12-07 01:00:00", "2026-12-07 13:00:20"} {
		t.Fatalf("coverage = %v", r.Coverage)
	}

	body := readGz(t, ArchivePath(l, day(2026, 12, 7, 0)))
	for _, want := range []string{
		archiveHeaderStart,
		"packageName: com.flclashtier",
		"exportTrigger: archive",
		"archiveDate: 2026-12-07",
		"logFormatVersion: 3",
		"auxCount: 2",
		"===== zt-events.log =====",
		"===== zt-datapath.log =====",
		"2026-12-07 01:00:00 [info] a",
		"2026-12-07 13:00:20 [ZT] z",
	} {
		if !strings.Contains(body, want) {
			t.Fatalf("archive missing %q\n---\n%s", want, body)
		}
	}
	// 流之间的顺序固定：zt-events 在 zt-datapath 之前。
	if strings.Index(body, "===== zt-events.log =====") > strings.Index(body, "===== zt-datapath.log =====") {
		t.Fatal("stream order broken")
	}
	if _, err := os.Stat(ArchivePath(l, day(2026, 12, 7, 0)) + ".tmp"); !os.IsNotExist(err) {
		t.Fatal("tmp file must be gone after successful build")
	}
}

func TestBuildDayNoData(t *testing.T) {
	l := newLayout(t)
	r, err := BuildDay(l, day(2026, 12, 6, 12), Header{PackageName: "com.flclashtier"}, day(2026, 12, 7, 0), false)
	if err != nil {
		t.Fatal(err)
	}
	if !r.NoData || r.Created {
		t.Fatalf("result = %+v, want NoData", r)
	}
}

func TestBuildDaySkipsExistingUnlessForced(t *testing.T) {
	l := newLayout(t)
	writeLive(t, l, "zt-events", day(2026, 12, 7, 1), "2026-12-07 01:00:00 [info] a")
	h := Header{PackageName: "com.flclashtier"}
	if _, err := BuildDay(l, day(2026, 12, 7, 23), h, day(2026, 12, 8, 0), false); err != nil {
		t.Fatal(err)
	}
	r, err := BuildDay(l, day(2026, 12, 7, 23), h, day(2026, 12, 8, 1), false)
	if err != nil || !r.Skipped {
		t.Fatalf("second build should be skipped: %+v err=%v", r, err)
	}
	r, err = BuildDay(l, day(2026, 12, 7, 23), h, day(2026, 12, 8, 2), true)
	if err != nil || !r.Created {
		t.Fatalf("force rebuild should create: %+v err=%v", r, err)
	}
}

func TestBuildDayRecoversFromStaleTmp(t *testing.T) {
	l := newLayout(t)
	writeLive(t, l, "zt-diag", day(2026, 12, 7, 1), "2026-12-07 01:00:00 [info] a")
	if err := os.MkdirAll(l.ArchiveDir, 0o755); err != nil {
		t.Fatal(err)
	}
	stale := ArchivePath(l, day(2026, 12, 7, 0)) + ".tmp"
	if err := os.WriteFile(stale, []byte("garbage from a killed process"), 0o644); err != nil {
		t.Fatal(err)
	}
	if _, err := BuildDay(l, day(2026, 12, 7, 23), Header{PackageName: "com.flclashtier"}, day(2026, 12, 8, 0), false); err != nil {
		t.Fatal(err)
	}
	if body := readGz(t, ArchivePath(l, day(2026, 12, 7, 0))); !strings.Contains(body, "2026-12-07 01:00:00") {
		t.Fatalf("archive content broken: %s", body)
	}
}

// 契约 v1 §5.3：时间不再触发删除。旧日包在预算充足时必须原封不动。
func TestNoTimeBasedDeletion(t *testing.T) {
	l := newLayout(t)
	l.MaxBytes = 1 << 20 // 预算远大于占用
	if err := os.MkdirAll(l.ArchiveDir, 0o755); err != nil {
		t.Fatal(err)
	}
	for d := 1; d <= 10; d++ {
		p := filepath.Join(l.ArchiveDir, time.Date(2026, 12, d, 0, 0, 0, 0, time.UTC).Format("2006-01-02")+".log.gz")
		if err := os.WriteFile(p, []byte("x"), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	ev, err := PruneToBudget(l, l.MaxBytes)
	if err != nil {
		t.Fatal(err)
	}
	if len(ev) != 0 {
		t.Fatalf("evictions = %+v, want none (time must not delete)", ev)
	}
	archives, _ := ScanArchives(l)
	if len(archives) != 10 {
		t.Fatalf("kept %d archives, want 10", len(archives))
	}
}

// 容量闸门：削到 budget×90% 以下，从最旧开始，reason 必须是 size。
func TestPruneToBudgetBySize(t *testing.T) {
	l := newLayout(t)
	if err := os.MkdirAll(l.ArchiveDir, 0o755); err != nil {
		t.Fatal(err)
	}
	for d := 1; d <= 5; d++ {
		p := filepath.Join(l.ArchiveDir, time.Date(2026, 12, d, 0, 0, 0, 0, time.UTC).Format("2006-01-02")+".log.gz")
		if err := os.WriteFile(p, []byte(strings.Repeat("x", 200)), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	ev, err := PruneToBudget(l, 450)
	if err != nil {
		t.Fatal(err)
	}
	if len(ev) != 3 {
		t.Fatalf("evictions = %+v, want 3", ev)
	}
	for _, e := range ev {
		if e.Reason != "size" {
			t.Fatalf("reason = %q, want size", e.Reason)
		}
	}
}

func TestPruneLiveWindow(t *testing.T) {
	l := newLayout(t)
	p7 := writeLive(t, l, "zt-events", day(2026, 12, 7, 1), "2026-12-07 01:00:00 [info] a")
	p8 := writeLive(t, l, "zt-events", day(2026, 12, 8, 1), "2026-12-08 01:00:00 [info] a")

	removed, err := PruneLive(l, day(2026, 12, 8, 3))
	if err != nil {
		t.Fatal(err)
	}
	if len(removed) != 0 {
		t.Fatalf("nothing should be removed at 03:00 (12h window still crosses midnight): %v", removed)
	}
	if _, err := os.Stat(p7); err != nil {
		t.Fatal("day-7 live must still exist at 03:00")
	}

	// 没日包就不删（live 是归档输入）：14:00 也不例外。
	removed, err = PruneLive(l, day(2026, 12, 8, 14))
	if err != nil {
		t.Fatal(err)
	}
	if len(removed) != 0 {
		t.Fatalf("live must not be pruned before its archive exists: %v", removed)
	}

	// 日包就位后才允许清。
	if err := os.MkdirAll(l.ArchiveDir, 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(ArchivePath(l, day(2026, 12, 7, 0)), []byte("fake"), 0o644); err != nil {
		t.Fatal(err)
	}
	removed, err = PruneLive(l, day(2026, 12, 8, 14))
	if err != nil {
		t.Fatal(err)
	}
	if len(removed) != 1 || removed[0] != "2026-12-07" {
		t.Fatalf("removed = %v, want [2026-12-07]", removed)
	}
	if _, err := os.Stat(p7); !os.IsNotExist(err) {
		t.Fatal("day-7 live should be gone after 13:00")
	}
	if _, err := os.Stat(p8); err != nil {
		t.Fatal("today's live must be kept")
	}
}

func TestCatchUpBuildsAndReportsMissing(t *testing.T) {
	l := newLayout(t)
	writeLive(t, l, "zt-events", day(2026, 12, 7, 2), "2026-12-07 02:00:00 [info] a")
	built, missing, err := CatchUp(l, day(2026, 12, 8, 9), Header{PackageName: "com.flclashtier"}, 3)
	if err != nil {
		t.Fatal(err)
	}
	if len(built) != 1 || built[0].Day != "2026-12-07" {
		t.Fatalf("built = %+v", built)
	}
	found := false
	for _, m := range missing {
		if m == "2026-12-06" {
			found = true
		}
	}
	if !found {
		t.Fatalf("2026-12-06 should be reported missing: %v", missing)
	}
	if _, err := os.Stat(ArchivePath(l, day(2026, 12, 7, 0))); err != nil {
		t.Fatal("archive for 12-07 should exist")
	}
}

// 归档与清理相互独立：建包成功才清 live，且绝不提前删旧归档。
func TestCatchUpPrunesLiveOnlyForArchivedDays(t *testing.T) {
	l := newLayout(t)
	p7 := writeLive(t, l, "zt-events", day(2026, 12, 7, 2), "2026-12-07 02:00:00 [info] a")
	rep, err := CatchUpReportOf(l, day(2026, 12, 8, 14), Header{PackageName: "com.flclashtier"}, 3)
	if err != nil {
		t.Fatal(err)
	}
	if len(rep.Built) != 1 || rep.Built[0].Day != "2026-12-07" {
		t.Fatalf("built = %+v", rep.Built)
	}
	if len(rep.LivePruned) != 1 || rep.LivePruned[0] != "2026-12-07" {
		t.Fatalf("live should be pruned only after its archive exists: %+v", rep.LivePruned)
	}
	if _, err := os.Stat(p7); !os.IsNotExist(err) {
		t.Fatal("archived day's live should be gone")
	}
}

// 建包失败：分卷与旧归档全部保留，一条都不删。
func TestCatchUpBuildFailureKeepsEverything(t *testing.T) {
	l := newLayout(t)
	old := writeLive(t, l, "zt-events", day(2026, 12, 7, 2), "2026-12-07 02:00:00 [info] a")
	if err := os.MkdirAll(l.ArchiveDir, 0o755); err != nil {
		t.Fatal(err)
	}
	prev := ArchivePath(l, day(2026, 12, 6, 0))
	if err := os.WriteFile(prev, []byte("old archive"), 0o644); err != nil {
		t.Fatal(err)
	}
	// 让建包必定失败：归档目录不可写。
	if err := os.Chmod(l.ArchiveDir, 0o500); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = os.Chmod(l.ArchiveDir, 0o755) })

	_, err := CatchUpReportOf(l, day(2026, 12, 8, 14), Header{PackageName: "com.flclashtier"}, 3)
	if err == nil {
		t.Fatal("expected build failure")
	}
	if _, err := os.Stat(old); err != nil {
		t.Fatal("live segment must be kept when archiving fails")
	}
	if st, err := os.Stat(prev); err != nil || st.Size() == 0 {
		t.Fatal("old archive must be kept when archiving fails")
	}
}

func TestCatchUpRespectsMaxBackfill(t *testing.T) {
	l := newLayout(t)
	for d := 4; d <= 7; d++ {
		writeLive(t, l, "zt-events", time.Date(2026, 12, d, 1, 0, 0, 0, time.UTC),
			time.Date(2026, 12, d, 1, 0, 0, 0, time.UTC).Format("2006-01-02 15:04:05")+" [info] a")
	}
	built, _, err := CatchUp(l, day(2026, 12, 8, 9), Header{PackageName: "com.flclashtier"}, 2)
	if err != nil {
		t.Fatal(err)
	}
	if len(built) != 2 {
		t.Fatalf("built %d days, want maxBackfill=2: %+v", len(built), built)
	}
}
