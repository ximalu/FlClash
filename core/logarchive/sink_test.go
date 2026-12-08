package logarchive

import (
	"os"
	"strings"
	"testing"
	"time"
)

func readFile(t *testing.T, p string) string {
	t.Helper()
	b, err := os.ReadFile(p)
	if err != nil {
		t.Fatal(err)
	}
	return string(b)
}

func TestFileSinkRotatesAtNoon(t *testing.T) {
	l := newLayout(t)
	clock := day(2026, 12, 7, 11)
	s := NewFileSink(l, "zt-events")
	s.now = func() time.Time { return clock }
	defer s.Close()

	if err := s.WriteLine([]byte("morning")); err != nil {
		t.Fatal(err)
	}
	morning := LivePath(l, "zt-events", day(2026, 12, 7, 11))
	if got := readFile(t, morning); got != "morning\n" {
		t.Fatalf("morning = %q", got)
	}

	clock = day(2026, 12, 7, 12)
	if err := s.WriteLine([]byte("afternoon")); err != nil {
		t.Fatal(err)
	}
	afternoon := LivePath(l, "zt-events", day(2026, 12, 7, 13))
	if got := readFile(t, afternoon); got != "afternoon\n" {
		t.Fatalf("afternoon = %q", got)
	}
	if !strings.Contains(morning, "-0.log") || !strings.Contains(afternoon, "-1.log") {
		t.Fatalf("segment naming wrong: %s / %s", morning, afternoon)
	}
}

func TestFileSinkDoesNotDoubleNewline(t *testing.T) {
	l := newLayout(t)
	s := NewFileSink(l, "zt-diag")
	s.now = func() time.Time { return day(2026, 12, 7, 1) }
	defer s.Close()
	if err := s.WriteLine([]byte("already-has-newline\n")); err != nil {
		t.Fatal(err)
	}
	if got := readFile(t, LivePath(l, "zt-diag", day(2026, 12, 7, 1))); got != "already-has-newline\n" {
		t.Fatalf("got %q", got)
	}
}

// 大小闸门：超过上限就滚到 .1，且 .1 不得被当作当日分卷（否则昨天尾巴会混进今天日包）。
func TestFileSinkSizeRolloverAndScanIgnoresIt(t *testing.T) {
	l := newLayout(t)
	s := NewFileSink(l, "zt-datapath")
	s.now = func() time.Time { return day(2026, 12, 7, 1) }
	s.maxBytes = 10
	defer s.Close()

	if err := s.WriteLine([]byte("0123456789")); err != nil { // 11 B with newline
		t.Fatal(err)
	}
	if err := s.WriteLine([]byte("second")); err != nil {
		t.Fatal(err)
	}

	base := LivePath(l, "zt-datapath", day(2026, 12, 7, 1))
	if got := readFile(t, base+".1"); !strings.HasPrefix(got, "0123456789") {
		t.Fatalf("rolled file = %q", got)
	}
	if got := readFile(t, base); got != "second\n" {
		t.Fatalf("new file = %q", got)
	}

	segs, err := DaySegments(l, day(2026, 12, 7, 0))
	if err != nil {
		t.Fatal(err)
	}
	if len(segs) != 1 || segs[0].Path != base {
		t.Fatalf("segments = %+v, want only the live segment", segs)
	}
}

func TestFileSinkReopenAfterClose(t *testing.T) {
	l := newLayout(t)
	s := NewFileSink(l, "app-diag")
	s.now = func() time.Time { return day(2026, 12, 7, 1) }
	if err := s.WriteLine([]byte("a")); err != nil {
		t.Fatal(err)
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	if err := s.WriteLine([]byte("b")); err != nil {
		t.Fatalf("write after close should reopen: %v", err)
	}
	_ = s.Close()
	if got := readFile(t, LivePath(l, "app-diag", day(2026, 12, 7, 1))); got != "a\nb\n" {
		t.Fatalf("got %q", got)
	}
}
