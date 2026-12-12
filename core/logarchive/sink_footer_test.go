package logarchive

import (
	"os"
	"strings"
	"testing"
	"time"
)

// 每卷关闭时必须写一行 [SEG] 自述：行数、首末时间、序号范围。
func TestFileSinkWritesSegmentFooter(t *testing.T) {
	l := newLayout(t)
	clk := time.Date(2026, 12, 12, 3, 0, 0, 0, time.UTC)
	s := NewFileSinkAt(l, "zt-events", func() time.Time { return clk })

	lines := []string{
		"2026-12-12 03:00:01Z [ZT] run start run=1 | w=1 m=1 b=aa r=1 s=1 n=1 i=0 q=1\n",
		"2026-12-12 03:00:02Z [ZT-SOCKET] bind gen=2 | w=2 m=2 b=aa r=1 s=2 n=1 i=0 q=2\n",
		"2026-12-12 03:00:03Z [ZT-SOCKET] rebind-ok prevGen=2 newGen=3 | w=3 m=3 b=aa r=1 s=3 n=1 i=0 q=3\n",
	}
	for _, ln := range lines {
		if err := s.WriteLine([]byte(ln)); err != nil {
			t.Fatal(err)
		}
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}

	p := LivePath(l, "zt-events", clk)
	b, err := os.ReadFile(p)
	if err != nil {
		t.Fatal(err)
	}
	got := string(b)
	if !strings.Contains(got, "[SEG] stream=zt-events") {
		t.Fatalf("missing footer:\n%s", got)
	}
	for _, want := range []string{"lines=3", "q=1..3", "first=2026-12-12 03:00:01", "last=2026-12-12 03:00:03", "closed=close"} {
		if !strings.Contains(got, want) {
			t.Fatalf("footer missing %q:\n%s", want, got)
		}
	}
}

// 空卷不写 footer（没有数据就没有自述）。
func TestFileSinkNoFooterWhenEmpty(t *testing.T) {
	l := newLayout(t)
	clk := time.Date(2026, 12, 12, 3, 0, 0, 0, time.UTC)
	s := NewFileSinkAt(l, "zt-events", func() time.Time { return clk })
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Stat(LivePath(l, "zt-events", clk)); !os.IsNotExist(err) {
		t.Fatalf("empty sink should not create a file")
	}
}
