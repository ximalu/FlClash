package logarchive

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

// 旧文件里跨两天的行：日包只能收当天那部分。
func TestDayPackageFallsBackToLegacyStreams(t *testing.T) {
	l := newLayout(t)
	d := day(2026, 12, 11, 0)
	writeLive(t, l, "zt-events", d, "2026-12-11 00:00:01 [ZT] run start")

	legacy := filepath.Join(logsDir(l), "zt-datapath.log")
	body := strings.Join([]string{
		"2026-12-10 23:59:59 [ZT] datapath wire rx=1",
		"2026-12-11 00:00:01 [ZT] datapath wire rx=2",
		"2026-12-11 11:59:59 [ZT] datapath wire rx=3",
	}, "\n") + "\n"
	if err := os.WriteFile(legacy, []byte(body), 0o644); err != nil {
		t.Fatal(err)
	}

	res, err := BuildDay(l, d, Header{}, d.Add(24*time.Hour), false)
	if err != nil {
		t.Fatal(err)
	}
	if !res.Created {
		t.Fatalf("expected archive created, got %+v", res)
	}

	got := readGz(t, ArchivePath(l, d))
	if !strings.Contains(got, "===== zt-datapath.log =====") {
		t.Fatalf("missing datapath section:\n%s", got)
	}
	if !strings.Contains(got, "rx=2") || !strings.Contains(got, "rx=3") {
		t.Fatalf("missing in-day datapath lines:\n%s", got)
	}
	if strings.Contains(got, "rx=1") {
		t.Fatalf("leaked previous-day line into package:\n%s", got)
	}
	// 事件流来自 live，旧 zt-events.log 不在回退表里。
	if strings.Contains(got, "zt-events.log =====\n2026-12-10") {
		t.Fatalf("unexpected legacy events section")
	}
}

// 该流当天已有 live 数据时，旧文件必须被跳过（否则接线后会重复）。
func TestLegacySkippedWhenLiveHasData(t *testing.T) {
	l := newLayout(t)
	d := day(2026, 12, 11, 0)
	writeLive(t, l, "zt-datapath", d, "2026-12-11 00:00:01 [ZT] datapath wire rx=99")

	legacy := filepath.Join(logsDir(l), "zt-datapath.log")
	if err := os.WriteFile(legacy, []byte("2026-12-11 00:00:02 [ZT] datapath wire rx=7\n"), 0o644); err != nil {
		t.Fatal(err)
	}

	if _, err := BuildDay(l, d, Header{}, d.Add(24*time.Hour), false); err != nil {
		t.Fatal(err)
	}
	got := readGz(t, ArchivePath(l, d))
	if !strings.Contains(got, "rx=99") {
		t.Fatalf("live datapath missing:\n%s", got)
	}
	if strings.Contains(got, "rx=7") {
		t.Fatalf("legacy datapath leaked despite live data:\n%s", got)
	}
}

// JSON 行按自带偏移换算，边界按本地日切。
func TestLegacyJSONUsesOffset(t *testing.T) {
	l := newLayout(t)
	d := day(2026, 12, 11, 0)

	legacy := filepath.Join(logsDir(l), "app-diag.log")
	body := strings.Join([]string{
		// UTC 2026-12-10 23:00 → 不在 12-11
		`{"t":"2026-12-11T07:00:00.000+08:00","tag":"zt-bind"}`,
		// UTC 2026-12-11 01:00 → 在 12-11
		`{"t":"2026-12-11T09:00:00.000+08:00","tag":"zt-bind"}`,
	}, "\n") + "\n"
	if err := os.WriteFile(legacy, []byte(body), 0o644); err != nil {
		t.Fatal(err)
	}

	if _, err := BuildDay(l, d, Header{}, d.Add(24*time.Hour), false); err != nil {
		t.Fatal(err)
	}
	got := readGz(t, ArchivePath(l, d))
	if !strings.Contains(got, "09:00:00") {
		t.Fatalf("expected in-day app-diag line:\n%s", got)
	}
	if strings.Contains(got, "07:00:00") {
		t.Fatalf("expected previous-day app-diag line to be excluded:\n%s", got)
	}
}

// 旧文件被截断到当天之后（导出后）时，不应再覆盖这一天。
func TestLegacyCoverageRejectsOutOfRangeFile(t *testing.T) {
	l := newLayout(t)
	d := day(2026, 12, 11, 0)

	legacy := filepath.Join(logsDir(l), "zt-diag.log")
	body := `{"t":"2026-12-11T20:00:00.000+08:00","x":1}` + "\n" // UTC 12:00 属于当天
	if err := os.WriteFile(legacy, []byte(body), 0o644); err != nil {
		t.Fatal(err)
	}
	ok, err := legacyCovers(legacy, true, d, d.AddDate(0, 0, 1))
	if err != nil {
		t.Fatal(err)
	}
	if !ok {
		t.Fatal("expected coverage true for same-day file")
	}

	// 换成第二天，应该不覆盖。
	ok, err = legacyCovers(legacy, true, d.AddDate(0, 0, 1), d.AddDate(0, 0, 2))
	if err != nil {
		t.Fatal(err)
	}
	if ok {
		t.Fatal("expected coverage false for next day")
	}
}

// Go 侧 zt-diag 的 t 不带偏移，必须按 UTC 解析；否则整条流会被判成
// 「当天没有数据」，回退静默失效。
func TestLegacyDiagNaiveTimestamp(t *testing.T) {
	l := newLayout(t)
	d := day(2026, 12, 11, 0)
	p := filepath.Join(logsDir(l), "zt-diag.log")
	body := `{"t":"2026-12-11T03:00:00.000","reason":"periodic"}` + "\n"
	if err := os.WriteFile(p, []byte(body), 0o644); err != nil {
		t.Fatal(err)
	}
	if _, err := BuildDay(l, d, Header{}, d.Add(24*time.Hour), false); err != nil {
		t.Fatal(err)
	}
	got := readGz(t, ArchivePath(l, d))
	if !strings.Contains(got, `"periodic"`) {
		t.Fatalf("naive-t diag line dropped:\n%s", got)
	}
}
