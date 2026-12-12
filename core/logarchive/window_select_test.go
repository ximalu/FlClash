package logarchive

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func writeSeg(t *testing.T, l Layout, name string, lines ...string) string {
	t.Helper()
	if err := os.MkdirAll(l.LiveDir, 0o755); err != nil {
		t.Fatal(err)
	}
	p := filepath.Join(l.LiveDir, name)
	if err := os.WriteFile(p, []byte(strings.Join(lines, "")), 0o644); err != nil {
		t.Fatal(err)
	}
	return p
}

// 选卷只看正文覆盖：+8 下名字 12-13 但内容在 UTC 12-12 17:00 的卷必须进本地 12-13；
// 名字 12-13 但内容只在 UTC 12-12 10:00 的卷不得进。
func TestDaySegmentsInWindowUsesContentAcrossTimezone(t *testing.T) {
	l := newLayout(t)
	l.Location = time.FixedZone("cst", 8*3600)

	a := writeSeg(t, l, "zt-events-20261213-0.log",
		"2026-12-12 17:00:00Z [ZT] a | q=1\n")
	b := writeSeg(t, l, "zt-diag-20261213-0.log",
		"2026-12-12 10:00:00Z [ZT] b | q=1\n")

	from := time.Date(2026, 12, 12, 16, 0, 0, 0, time.UTC) // 本地 12-13 00:00
	to := from.AddDate(0, 0, 1)
	segs, unv, err := DaySegmentsInWindow(l, from, to)
	if err != nil {
		t.Fatal(err)
	}
	if len(unv) != 0 {
		t.Fatalf("unverified = %v", unv)
	}
	var got []string
	for _, s := range segs {
		got = append(got, filepath.Base(s.Path))
	}
	if len(got) != 1 || got[0] != filepath.Base(a) {
		t.Fatalf("selected = %v, want only %s (b must be excluded by content)", got, filepath.Base(a))
	}
	_ = b
}

// 时间非单调（时钟回拨）时取 min/max，而不是 first/last。
func TestDaySegmentsInWindowNonMonotonic(t *testing.T) {
	l := newLayout(t)
	p := writeSeg(t, l, "zt-events-20261212-1.log",
		"2026-12-12 12:00:00Z [ZT] a | q=1\n",
		"2026-12-12 09:00:00Z [ZT] b | q=2\n",
		"2026-12-12 11:00:00Z [ZT] c | q=3\n")
	from := time.Date(2026, 12, 12, 10, 0, 0, 0, time.UTC)
	to := time.Date(2026, 12, 12, 10, 30, 0, 0, time.UTC)
	segs, _, err := DaySegmentsInWindow(l, from, to)
	if err != nil {
		t.Fatal(err)
	}
	if len(segs) != 1 || segs[0].Path != p {
		t.Fatalf("non-monotonic segment must intersect via min/max: %+v", segs)
	}
}

// 非空但无可信时间戳 → 保守纳入并标记；空文件 → 不纳入。
func TestDaySegmentsInWindowUnverifiedAndEmpty(t *testing.T) {
	l := newLayout(t)
	bad := writeSeg(t, l, "zt-diag-20261212-1.log", "no timestamp here\n")
	empty := writeSeg(t, l, "zt-diag-20261212-0.log")
	from := time.Date(2026, 12, 12, 0, 0, 0, 0, time.UTC)
	to := from.AddDate(0, 0, 1)
	segs, unv, err := DaySegmentsInWindow(l, from, to)
	if err != nil {
		t.Fatal(err)
	}
	if len(segs) != 1 || segs[0].Path != bad {
		t.Fatalf("unverified segment must be included conservatively: %+v", segs)
	}
	if len(unv) != 1 || unv[0] != filepath.Base(bad) {
		t.Fatalf("unverified list = %v", unv)
	}
	for _, s := range segs {
		if s.Path == empty {
			t.Fatalf("empty segment must not be included")
		}
	}
}
