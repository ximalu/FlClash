package logpipe

import (
	"errors"
	"strings"
	"sync"
	"testing"
	"time"

	"core/logarchive"
	"core/logring"
)

// ---- 测试桩 ----

type memSink struct {
	mu    sync.Mutex
	lines []string
}

func (m *memSink) WriteLine(b []byte) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.lines = append(m.lines, string(b))
	return nil
}

func (m *memSink) all() string {
	m.mu.Lock()
	defer m.mu.Unlock()
	return strings.Join(m.lines, "")
}

func (m *memSink) count() int {
	m.mu.Lock()
	defer m.mu.Unlock()
	return len(m.lines)
}

// failSink 永远报错，用来验证「写失败必须可见」。
type failSink struct{ n int }

func (f *failSink) WriteLine([]byte) error {
	f.n++
	return errors.New("disk full")
}

// blockingSink 卡住写端，用来验证「关闭超时必须能返回且报不完整」。
type blockingSink struct{ release chan struct{} }

func (b *blockingSink) WriteLine([]byte) error {
	<-b.release
	return nil
}

// ---- 假时钟 ----

type fakeClock struct {
	mu sync.Mutex
	t  time.Time
}

func newClock(t time.Time) *fakeClock { return &fakeClock{t: t} }
func (c *fakeClock) Now() time.Time {
	c.mu.Lock()
	defer c.mu.Unlock()
	return c.t
}
func (c *fakeClock) Add(d time.Duration) {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.t = c.t.Add(d)
}

// ---- 构造辅助 ----

type harness struct {
	p     *Pipeline
	clock *fakeClock
	sinks map[Stream]*memSink
	gens  func() (uint64, uint64)
}

func newHarness(t *testing.T, opt func(*Config)) *harness {
	t.Helper()
	root := t.TempDir()
	clk := newClock(time.Date(2026, 12, 8, 15, 0, 0, 0, time.UTC))
	h := &harness{clock: clk, sinks: map[Stream]*memSink{}}
	cfg := Config{
		Layout: logarchive.Layout{
			LiveDir:    root + "/live",
			ArchiveDir: root + "/archive",
			Location:   time.UTC,
		},
		RunID:  7,
		BootID: "a1b2c3d4",
		Now:    clk.Now,
		Mono:   clk.Now,
		NewSink: func(s Stream) logring.Sink {
			m := &memSink{}
			h.sinks[s] = m
			return m
		},
		CloseTimeout: 2 * time.Second,
		RingSlots:    64,
	}
	if opt != nil {
		opt(&cfg)
	}
	p, err := New(cfg)
	if err != nil {
		t.Fatalf("New: %v", err)
	}
	h.p = p
	t.Cleanup(func() { _ = p.Close("cleanup") })
	return h
}

func (h *harness) sink(s Stream) *memSink { return h.sinks[s] }

// ---- 基础写入 ----

func TestEventAndCriticalReachTheirStreams(t *testing.T) {
	h := newHarness(t, nil)
	if !h.p.Event(Datapath, "DP", "frames=%d rx=%d", 3, 9) {
		t.Fatal("Event rejected")
	}
	if !h.p.Critical(Diag, "ZT-INC", "open id=%d", 1) {
		t.Fatal("Critical rejected")
	}
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}

	dp := h.sink(Datapath).all()
	if !strings.Contains(dp, "[DP] frames=3 rx=9") {
		t.Fatalf("datapath line missing: %q", dp)
	}
	if !strings.Contains(dp, "| w=") || !strings.Contains(dp, "r=7") {
		t.Fatalf("meta suffix missing: %q", dp)
	}
	if _, err := time.Parse("2006-01-02 15:04:05", dp[:19]); err != nil {
		t.Fatalf("line must start with a parseable local timestamp: %q (%v)", dp[:19], err)
	}
	if !strings.Contains(h.sink(Diag).all(), "open id=1") {
		t.Fatal("diag line missing")
	}
	if h.sink(Events).count() != 0 {
		t.Fatal("events stream should be empty in this test")
	}
}

// 行首时间必须是 UTC（与现有 Go 侧日志一致）；注入一个 +08:00 的时钟验证换算。
func TestLinePrefixIsUTC(t *testing.T) {
	cst := time.FixedZone("CST", 8*3600)
	clk := newClock(time.Date(2026, 12, 8, 23, 30, 0, 0, cst))
	root := t.TempDir()
	m := &memSink{}
	p, err := New(Config{
		Layout: logarchive.Layout{
			LiveDir:    root + "/live",
			ArchiveDir: root + "/archive",
			Location:   time.UTC,
		},
		RunID:        1,
		Now:          clk.Now,
		Mono:         clk.Now,
		NewSink:      func(Stream) logring.Sink { return m },
		CloseTimeout: time.Second,
	})
	if err != nil {
		t.Fatal(err)
	}
	p.Event(Events, "T", "x")
	if err := p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	// 2026-12-08 23:30 CST == 2026-12-08 15:30 UTC
	if !strings.HasPrefix(m.all(), "2026-12-08 15:30:00") {
		t.Fatalf("line prefix should be UTC, got %q", m.all()[:30])
	}
}

func TestDeepWritesRingOnly(t *testing.T) {
	h := newHarness(t, nil)
	if !h.p.Deep("DEEP", "paths=%d", 2) {
		t.Fatal("Deep rejected")
	}
	s := h.p.Stats()
	if s.Ring.Len != 1 {
		t.Fatalf("ring len = %d, want 1", s.Ring.Len)
	}
	for st, m := range h.sinks {
		if m.count() != 0 {
			t.Fatalf("stream %s got %d lines, want 0", st, m.count())
		}
	}
}

func TestCloseRejectsFurtherEvents(t *testing.T) {
	h := newHarness(t, nil)
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	if h.p.Event(Events, "X", "after close") {
		t.Fatal("Event must be rejected after Close")
	}
	if h.p.Critical(Events, "X", "after close") {
		t.Fatal("Critical must be rejected after Close")
	}
	if h.p.Deep("X", "after close") {
		t.Fatal("Deep must be rejected after Close")
	}
	if got := h.p.Stats().RejectedAfterClose; got != 3 {
		t.Fatalf("RejectedAfterClose = %d, want 3", got)
	}
	if got := h.p.Stats().Closed; !got {
		t.Fatal("Stats().Closed = false")
	}
}

// ---- 抖动限流 ----

func TestObserveStateMergesJitter(t *testing.T) {
	h := newHarness(t, func(c *Config) {
		c.Limiter = logring.NewLimiterWith(50*time.Millisecond, 100*time.Millisecond, 300*time.Millisecond)
	})
	if !h.p.ObserveState("net", "wifi") {
		t.Fatal("first value should be emitted immediately")
	}
	for i := 0; i < 5; i++ {
		h.clock.Add(5 * time.Millisecond)
		v := "cellular"
		if i%2 == 0 {
			v = "wifi"
		}
		h.p.ObserveState("net", v)
	}
	h.clock.Add(400 * time.Millisecond)
	h.p.flushStates()
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	n := strings.Count(h.sink(Events).all(), "cat=net")
	if n == 0 || n > 3 {
		t.Fatalf("6 raw changes produced %d lines, want 1..3 (merged)", n)
	}
}
