package logring

import (
	"bytes"
	"strings"
	"sync"
	"testing"
)

func TestRingOverwritesOldest(t *testing.T) {
	r := NewRing(3)
	for _, s := range []string{"a", "b", "c", "d"} {
		r.Append([]byte(s))
	}
	st := r.Stats()
	if st.Len != 3 || st.Dropped != 1 || st.Appended != 4 {
		t.Fatalf("stats = %+v, want Len=3 Dropped=1 Appended=4", st)
	}
	var buf bytes.Buffer
	n, err := r.Snapshot(&buf)
	if err != nil || n != 3 {
		t.Fatalf("snapshot n=%d err=%v", n, err)
	}
	if got := buf.String(); got != "b\nc\nd\n" {
		t.Fatalf("snapshot = %q, want oldest-first b,c,d", got)
	}
}

func TestRingTruncatesToMaxLine(t *testing.T) {
	r := NewRing(2)
	r.Append([]byte(strings.Repeat("x", 400)))
	st := r.Stats()
	if st.Truncated != 1 {
		t.Fatalf("Truncated=%d, want 1", st.Truncated)
	}
	var buf bytes.Buffer
	if _, err := r.Snapshot(&buf); err != nil {
		t.Fatal(err)
	}
	if got := len(strings.TrimSuffix(buf.String(), "\n")); got != maxLine {
		t.Fatalf("stored len=%d, want %d", got, maxLine)
	}
}

func TestRingTryAppendDropsWhenFull(t *testing.T) {
	r := NewRing(2)
	if !r.TryAppend([]byte("a")) || !r.TryAppend([]byte("b")) {
		t.Fatal("first two should fit")
	}
	if r.TryAppend([]byte("c")) {
		t.Fatal("third should be refused")
	}
	st := r.Stats()
	if st.Len != 2 || st.Dropped != 0 {
		t.Fatalf("queue semantics broken: %+v", st)
	}
}

func TestRingPopOrder(t *testing.T) {
	r := NewRing(4)
	for _, s := range []string{"1", "2", "3"} {
		r.Append([]byte(s))
	}
	dst := make([]byte, SlotSize)
	for _, want := range []string{"1", "2", "3"} {
		n, ok := r.Pop(dst)
		if !ok || string(dst[:n]) != want {
			t.Fatalf("pop = %q ok=%v want %q", dst[:n], ok, want)
		}
	}
	if _, ok := r.Pop(dst); ok {
		t.Fatal("pop on empty should return false")
	}
}

// 数据面会高频调用 Append，必须零分配。
func TestRingAppendNoAlloc(t *testing.T) {
	r := NewRing(SlotCount)
	line := []byte("2026-12-08 w=1796700000000 s=466 i=0 sendto failed errno=ENETUNREACH dst=1.2.3.4:9993")
	if allocs := testing.AllocsPerRun(1000, func() { r.Append(line) }); allocs != 0 {
		t.Fatalf("Append allocates %.1f per call, want 0", allocs)
	}
}

func TestRingConcurrent(t *testing.T) {
	r := NewRing(256)
	var wg sync.WaitGroup
	for i := 0; i < 8; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			dst := make([]byte, SlotSize)
			for j := 0; j < 2000; j++ {
				r.Append([]byte("line"))
				r.Pop(dst)
				r.Stats()
			}
		}()
	}
	wg.Wait()
}
