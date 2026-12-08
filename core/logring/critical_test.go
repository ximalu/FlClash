package logring

import (
	"fmt"
	"sync"
	"testing"
	"time"
)

// slowCollect 是“能收但慢”的写端：用来制造普通道拥堵。
type slowCollect struct {
	d  time.Duration
	mu sync.Mutex
	ls []string
}

func (s *slowCollect) WriteLine(b []byte) error {
	time.Sleep(s.d)
	s.mu.Lock()
	s.ls = append(s.ls, string(b))
	s.mu.Unlock()
	return nil
}

func (s *slowCollect) snapshot() []string {
	s.mu.Lock()
	defer s.mu.Unlock()
	out := make([]string, len(s.ls))
	copy(out, s.ls)
	return out
}

// gate 写端：所有写入都等同一道门，用于确定性地制造积压。
type gate struct {
	mu   sync.Mutex
	ls   []string
	ch   chan struct{}
	once sync.Once
}

func (g *gate) release() { g.once.Do(func() { close(g.ch) }) }

func (g *gate) WriteLine(b []byte) error {
	<-g.ch
	g.mu.Lock()
	g.ls = append(g.ls, string(b))
	g.mu.Unlock()
	return nil
}

func (g *gate) snapshot() []string {
	g.mu.Lock()
	defer g.mu.Unlock()
	out := make([]string, len(g.ls))
	copy(out, g.ls)
	return out
}

// 保证一：普通风暴不能挤掉关键事件。
// 注意：这条只证明“普通道拥挤不影响关键道”，不证明关键道自身过载时的行为（见下一条）。
func TestCriticalSurvivesNormalStorm(t *testing.T) {
	sink := &slowCollect{d: 200 * time.Microsecond}
	w := newWriterLanes(sink, 16, 64) // 普通道故意做得很小

	const crit = 20
	for i := 0; i < 50000; i++ {
		w.Offer([]byte("normal-storm-line"))
		if i%2500 == 0 && i/2500 < crit {
			if !w.OfferCritical([]byte(fmt.Sprintf("CRIT-%02d", i/2500))) {
				t.Fatalf("critical %d was refused under normal storm", i/2500)
			}
		}
	}
	st := w.Stats()
	if st.Dropped == 0 {
		t.Fatalf("normal storm should have dropped; stats=%+v", st)
	}
	if st.CriticalDropped != 0 || st.CriticalEnqueued != crit {
		t.Fatalf("critical lane must not be affected by normal storm: %+v", st)
	}
	w.Close()
	st = w.Stats()
	if st.CriticalWritten != crit {
		t.Fatalf("critical written=%d, want %d", st.CriticalWritten, crit)
	}
	seen := 0
	for _, line := range sink.snapshot() {
		if len(line) >= 5 && line[:5] == "CRIT-" {
			seen++
		}
	}
	if seen != crit {
		t.Fatalf("sink saw %d critical lines, want %d", seen, crit)
	}
}

// 保证二：关键道自身也满时 —— 有界、计数、可见，不静默也不无限增长。
func TestCriticalOverflowIsBoundedAndObservable(t *testing.T) {
	sink := &gate{ch: make(chan struct{})} // 完全堵住消费者
	w := newWriterLanes(sink, 8, 4)        // 关键道只有 4 格

	const pushed = 50
	for i := 0; i < pushed; i++ {
		w.OfferCritical([]byte(fmt.Sprintf("c%02d", i)))
	}
	st := w.Stats()
	if st.CriticalEnqueued+st.CriticalDropped != pushed {
		t.Fatalf("accounting broken: %+v", st)
	}
	if st.CriticalDropped == 0 {
		t.Fatalf("overflow must drop some critical lines (bounded), stats=%+v", st)
	}
	if st.CriticalQueueLen > st.CriticalCapacity {
		t.Fatalf("critical queue grew beyond capacity: %+v", st)
	}
	if st.CriticalOverflowAtMs == 0 {
		t.Fatal("overflow must be observable (CriticalOverflowAtMs)")
	}

	sink.release()
	w.Close()
	st = w.Stats()
	if st.CriticalWritten+st.CriticalDropped != pushed {
		t.Fatalf("final accounting broken: %+v", st)
	}
}

// 保证三：溢出后开背压窗口，普通事件立即拒收并计数（把消费者让给关键道）。
func TestCriticalOverflowShedsNormalTraffic(t *testing.T) {
	sink := &gate{ch: make(chan struct{})}
	w := newWriterLanes(sink, 64, 2)

	if !w.Offer([]byte("before-overflow")) {
		t.Fatal("normal offer should be accepted before any overflow")
	}
	for i := 0; i < 20; i++ {
		w.OfferCritical([]byte("c"))
	}
	if w.Stats().CriticalOverflowAtMs == 0 {
		t.Fatal("setup failed: no overflow recorded")
	}
	if w.Offer([]byte("after-overflow")) {
		t.Fatal("normal offer must be shed during the backpressure window")
	}
	if w.Stats().Dropped < 1 {
		t.Fatal("shed normal line must be counted in Dropped")
	}

	sink.release()
	w.Close()
}

// 保证四：两道同时有积压时，消费者先交付关键道。
func TestCriticalDrainsBeforeNormal(t *testing.T) {
	sink := &gate{ch: make(chan struct{})}
	w := newWriterLanes(sink, 200, 64)

	for i := 0; i < 5; i++ {
		w.Offer([]byte(fmt.Sprintf("N%02d", i)))
	}
	for i := 0; i < 5; i++ {
		w.OfferCritical([]byte(fmt.Sprintf("C%02d", i)))
	}
	sink.release()
	w.Close()

	lines := sink.snapshot()
	lastCrit, lastNormal := -1, -1
	for i, line := range lines {
		if line[0] == 'C' {
			lastCrit = i
		} else {
			lastNormal = i
		}
	}
	if lastCrit < 0 || lastNormal < 0 {
		t.Fatalf("both lanes should deliver, got %v", lines)
	}
	if lastCrit > lastNormal {
		t.Fatalf("critical lines delivered after normal backlog: %v", lines)
	}
}
