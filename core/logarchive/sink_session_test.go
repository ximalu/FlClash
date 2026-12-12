package logarchive

import (
	"os"
	"strings"
	"testing"
	"time"
)

// [SEG] 一行 = 一次写入会话。同一文件被重开时，必须产生两条独立的 [SEG]，
// 而不是把第二次的 lines 冒充整卷行数。
func TestFileSinkSessionFooterPerOpen(t *testing.T) {
	l := newLayout(t)
	clk := time.Date(2026, 12, 12, 3, 0, 0, 0, time.UTC)
	now := func() time.Time { return clk }

	s1 := NewFileSinkAtRun(l, "zt-events", now, 7)
	linesA := []string{
		"2026-12-12 03:00:01Z [ZT] a | q=1\n",
		"2026-12-12 03:00:02Z [ZT] b | q=2\n",
		"2026-12-12 03:00:03Z [ZT] c | q=3\n",
	}
	for _, ln := range linesA {
		if err := s1.WriteLine([]byte(ln)); err != nil {
			t.Fatal(err)
		}
	}
	if err := s1.Close(); err != nil {
		t.Fatal(err)
	}
	p := LivePath(l, "zt-events", clk)
	st, err := os.Stat(p)
	if err != nil {
		t.Fatal(err)
	}
	offset := st.Size()

	// 重开同一卷（模拟 VPN 停止后再启动），新 run。
	s2 := NewFileSinkAtRun(l, "zt-events", now, 8)
	linesB := []string{
		"2026-12-12 03:10:01Z [ZT] d | q=1\n",
		"2026-12-12 03:10:02Z [ZT] e | q=2\n",
	}
	for _, ln := range linesB {
		if err := s2.WriteLine([]byte(ln)); err != nil {
			t.Fatal(err)
		}
	}
	if err := s2.Close(); err != nil {
		t.Fatal(err)
	}

	body, err := os.ReadFile(p)
	if err != nil {
		t.Fatal(err)
	}
	var footers []string
	for _, ln := range strings.Split(string(body), "\n") {
		if strings.HasPrefix(ln, "[SEG]") {
			footers = append(footers, ln)
		}
	}
	if len(footers) != 2 {
		t.Fatalf("footers = %d, want 2: %v", len(footers), footers)
	}
	// 会话 1：offset=0、3 行、q 1..3
	for _, want := range []string{"run=7", "offset=0", "lines=3", "q=1..3", "closed=close"} {
		if !strings.Contains(footers[0], want) {
			t.Fatalf("footer1 missing %q: %s", want, footers[0])
		}
	}
	// 会话 2：offset=会话1末尾、2 行、q 从 1 重新开始（每 run 重置）
	wantOffset := "offset=" + itoa(offset)
	for _, want := range []string{"run=8", wantOffset, "lines=2", "q=1..2", "closed=close"} {
		if !strings.Contains(footers[1], want) {
			t.Fatalf("footer2 missing %q: %s", want, footers[1])
		}
	}
	// 会话 2 的 bytes 必须等于 offset + 本次 sbytes
	sess2 := int64(len(linesB[0]) + len(linesB[1]))
	if !strings.Contains(footers[1], "sbytes="+itoa(sess2)) {
		t.Fatalf("footer2 sbytes wrong: %s (want %d)", footers[1], sess2)
	}
	if !strings.Contains(footers[1], "bytes="+itoa(offset+sess2)) {
		t.Fatalf("footer2 bytes wrong: %s (want %d)", footers[1], offset+sess2)
	}
}

// 跨 12:00 换卷：rotate 的 [SEG] 只算本卷本会话。
func TestFileSinkRotateFooterIsSessionScoped(t *testing.T) {
	l := newLayout(t)
	clk := time.Date(2026, 12, 12, 11, 59, 0, 0, time.UTC)
	now := func() time.Time { return clk }
	s := NewFileSinkAtRun(l, "zt-events", now, 3)
	first := "2026-12-12 11:59:30Z [ZT] a | q=1\n"
	if err := s.WriteLine([]byte(first)); err != nil {
		t.Fatal(err)
	}
	clk = time.Date(2026, 12, 12, 12, 0, 5, 0, time.UTC)
	if err := s.WriteLine([]byte("2026-12-12 12:00:05Z [ZT] b | q=2\n")); err != nil {
		t.Fatal(err)
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}

	old, err := os.ReadFile(LivePath(l, "zt-events", time.Date(2026, 12, 12, 11, 59, 0, 0, time.UTC)))
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(old), "closed=rotate") || !strings.Contains(string(old), "lines=1") {
		t.Fatalf("rotate footer wrong: %s", old)
	}
	if !strings.Contains(string(old), "sbytes="+itoa(int64(len(first)))) {
		t.Fatalf("rotate footer sbytes should only cover this session: %s", old)
	}
}

func itoa(v int64) string {
	if v == 0 {
		return "0"
	}
	var buf []byte
	for v > 0 {
		buf = append([]byte{byte('0' + v%10)}, buf...)
		v /= 10
	}
	return string(buf)
}
