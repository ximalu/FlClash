package logring

import (
	"errors"
	"fmt"
	"sync"
	"testing"
	"time"
)

type collectSink struct {
	mu    sync.Mutex
	lines []string
}

func (c *collectSink) WriteLine(line []byte) error {
	c.mu.Lock()
	c.lines = append(c.lines, string(line))
	c.mu.Unlock()
	return nil
}

func (c *collectSink) snapshot() []string {
	c.mu.Lock()
	defer c.mu.Unlock()
	out := make([]string, len(c.lines))
	copy(out, c.lines)
	return out
}

type slowSink struct{ d time.Duration }

func (s slowSink) WriteLine([]byte) error { time.Sleep(s.d); return nil }

type failSink struct {
	mu     sync.Mutex
	left   int
	failed int
}

func (f *failSink) WriteLine([]byte) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.left > 0 {
		f.left--
		f.failed++
		return errors.New("write failed")
	}
	return nil
}

func TestWriterDeliversInOrder(t *testing.T) {
	sink := &collectSink{}
	w := NewWriter(sink, 1024)
	for i := 0; i < 1000; i++ {
		if !w.Offer([]byte(fmt.Sprintf("line-%04d", i))) {
			t.Fatalf("offer %d refused", i)
		}
	}
	w.Close()
	got := sink.snapshot()
	if len(got) != 1000 {
		t.Fatalf("delivered %d lines, want 1000", len(got))
	}
	for i, line := range got {
		if want := fmt.Sprintf("line-%04d", i); line != want {
			t.Fatalf("line %d = %q, want %q (order broken)", i, line, want)
		}
	}
}

// 核心约束：写端慢不能把数据面拖慢；队列满只能丢并计数。
func TestWriterNeverBlocksAndCountsDrops(t *testing.T) {
	w := NewWriter(slowSink{d: 2 * time.Millisecond}, 8)
	var maxOffer time.Duration
	for i := 0; i < 300; i++ {
		start := time.Now()
		w.Offer([]byte(fmt.Sprintf("storm-%03d", i)))
		if d := time.Since(start); d > maxOffer {
			maxOffer = d
		}
	}
	if maxOffer > 5*time.Millisecond {
		t.Fatalf("max Offer latency %v, want <=5ms (was the data path blocked?)", maxOffer)
	}
	st := w.Stats()
	if st.Dropped == 0 {
		t.Fatalf("want drops when queue is full, stats=%+v", st)
	}
	w.Close()
	st = w.Stats()
	if st.Enqueued+st.Dropped != 300 {
		t.Fatalf("accounting broken: enqueued=%d dropped=%d", st.Enqueued, st.Dropped)
	}
}

func TestWriterSinkErrorIsCountedNotFatal(t *testing.T) {
	sink := &failSink{left: 3}
	w := NewWriter(sink, 16)
	for i := 0; i < 5; i++ {
		w.Offer([]byte("x"))
	}
	w.Close()
	st := w.Stats()
	if st.Failed != 3 {
		t.Fatalf("Failed=%d, want 3", st.Failed)
	}
	if st.Written != 2 {
		t.Fatalf("Written=%d, want 2", st.Written)
	}
}

func TestWriterCloseDrains(t *testing.T) {
	sink := &collectSink{}
	w := NewWriter(sink, 64)
	for i := 0; i < 5; i++ {
		w.Offer([]byte("drain"))
	}
	w.Close()
	if got := len(sink.snapshot()); got != 5 {
		t.Fatalf("delivered %d after Close, want 5", got)
	}
}

func TestWriterNilSinkStillCounts(t *testing.T) {
	w := NewWriter(nil, 32)
	for i := 0; i < 10; i++ {
		w.Offer([]byte("x"))
	}
	w.Close()
	if st := w.Stats(); st.Written != 10 {
		t.Fatalf("Written=%d, want 10", st.Written)
	}
}

func TestWriterStormAccounting(t *testing.T) {
	sink := &collectSink{}
	w := NewWriter(sink, QueueSlots)
	line := []byte("2026-12-08 w=1 m=2 b=deadbeef r=1 s=466 n=10 i=0 sendto failed errno=ENETUNREACH")
	const n = 50000
	var maxOffer time.Duration
	for i := 0; i < n; i++ {
		start := time.Now()
		w.Offer(line)
		if d := time.Since(start); d > maxOffer {
			maxOffer = d
		}
	}
	if maxOffer > 10*time.Millisecond {
		t.Fatalf("max Offer latency %v under 50k-line storm", maxOffer)
	}
	w.Close()
	st := w.Stats()
	if st.Enqueued+st.Dropped != n {
		t.Fatalf("accounting broken under storm: %+v", st)
	}
}

func TestAppendMetaFormat(t *testing.T) {
	buf := AppendMeta(nil, Meta{WallMs: 1796700000000, MonoMs: 12345, BootID: "deadbeef", RunID: 3, SocketGen: 466, NodeGen: 10, IncidentID: 7})
	want := "w=1796700000000 m=12345 b=deadbeef r=3 s=466 n=10 i=7"
	if string(buf) != want {
		t.Fatalf("meta = %q, want %q", buf, want)
	}
}
