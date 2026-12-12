package logarchive

import (
	"strings"
	"testing"
	"time"
)

// 日包 header 必须带上实际档位与“保守纳入”标记（与 Dart 导出头同名）。
func TestBuildDayHeaderCarriesVerbosityAndUnverified(t *testing.T) {
	l := newLayout(t)
	writeSeg(t, l, "zt-events-20261208-0.log", "2026-12-08 01:00:00Z [ZT] payload-a | q=1\n")
	writeSeg(t, l, "zt-diag-20261208-0.log", "garbage-no-timestamp\n")

	res, err := BuildDay(l, time.Date(2026, 12, 8, 12, 0, 0, 0, time.UTC),
		Header{PackageName: "com.flclashtier", LogFormat: 3, Verbosity: "detail"},
		time.Date(2026, 12, 8, 13, 0, 0, 0, time.UTC), true)
	if err != nil {
		t.Fatal(err)
	}
	if !res.Created {
		t.Fatalf("archive not created: %+v", res)
	}
	body := readGz(t, ArchivePath(l, time.Date(2026, 12, 8, 12, 0, 0, 0, time.UTC)))
	for _, want := range []string{
		"scope: archive",
		"archiveDate: 2026-12-08",
		"logVerbosity: detail",
		"auxCount: 2",
		"unverifiedSegments: 1 zt-diag-20261208-0.log",
		"payload-a",
	} {
		if !strings.Contains(body, want) {
			t.Fatalf("header/body missing %q:\n%s", want, body)
		}
	}
}

// 跨本地日边界的分卷会同时进相邻两天的日包 —— 这是已知语义（整卷拼接），
// 写成测试，避免以后被当成 bug “修”掉。
func TestBuildDayCrossesLocalBoundaryByDesign(t *testing.T) {
	l := newLayout(t)
	l.Location = time.FixedZone("cst", 8*3600)
	// UTC 15:00 = 本地 12-08 23:00；UTC 17:00 = 本地 12-09 01:00
	writeSeg(t, l, "zt-events-20261208-1.log",
		"2026-12-08 15:00:00Z [ZT] before-midnight | q=1\n",
		"2026-12-08 17:00:00Z [ZT] after-midnight | q=2\n")
	h := Header{PackageName: "com.flclashtier", LogFormat: 3, Verbosity: "brief"}
	d8 := time.Date(2026, 12, 8, 12, 0, 0, 0, time.UTC)
	d9 := time.Date(2026, 12, 9, 12, 0, 0, 0, time.UTC)
	if _, err := BuildDay(l, d8, h, d8.Add(time.Hour), false); err != nil {
		t.Fatal(err)
	}
	if _, err := BuildDay(l, d9, h, d9.Add(time.Hour), false); err != nil {
		t.Fatal(err)
	}
	b8 := readGz(t, ArchivePath(l, d8))
	b9 := readGz(t, ArchivePath(l, d9))
	for name, body := range map[string]string{"day8": b8, "day9": b9} {
		if !strings.Contains(body, "before-midnight") || !strings.Contains(body, "after-midnight") {
			t.Fatalf("%s should contain the whole crossing segment:\n%s", name, body)
		}
	}
}
