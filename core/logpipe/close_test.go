package logpipe

import (
	"errors"
	"strings"
	"testing"
	"time"

	"core/logring"
)

// 排空：入队的都要写出去，并且不报不完整。
func TestCloseDrainsAllQueued(t *testing.T) {
	h := newHarness(t, nil)
	const nCrit, nNorm = 300, 2000
	accepted := 0
	for i := 0; i < nCrit; i++ {
		if !h.p.Critical(Datapath, "DP", "i=%d", i) {
			t.Fatalf("critical rejected at %d (critical lane must not be starved)", i)
		}
		accepted++
	}
	for i := 0; i < nNorm; i++ {
		if h.p.Event(Datapath, "DPN", "i=%d", i) {
			accepted++
		}
	}
	if err := h.p.Close("drain"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	if got := h.sink(Datapath).count(); got != accepted {
		t.Fatalf("written = %d, want %d (every accepted line must be on disk)", got, accepted)
	}
	cs := h.p.Stats().Close
	if cs.Undrained != 0 || cs.UndrainedCritical != 0 || cs.TimedOut {
		t.Fatalf("close stats = %+v", cs)
	}
}

// 写端卡死：Close 必须在超时后返回，并明确报「不完整」。
func TestCloseTimeoutReportsIncomplete(t *testing.T) {
	block := &blockingSink{release: make(chan struct{})}
	defer close(block.release)

	h := newHarness(t, func(c *Config) {
		c.CloseTimeout = 150 * time.Millisecond
		c.NewSink = func(Stream) logring.Sink { return block }
	})
	h.sinks = map[Stream]*memSink{} // 本用例不经过 memSink

	for i := 0; i < 50; i++ {
		h.p.Critical(Events, "ZT-INC", "i=%d", i)
	}
	err := h.p.Close("stuck")
	if !errors.Is(err, ErrCloseIncomplete) {
		t.Fatalf("err = %v, want ErrCloseIncomplete", err)
	}
	cs := h.p.Stats().Close
	if !cs.TimedOut {
		t.Fatalf("TimedOut = false, stats = %+v", cs)
	}
	if cs.UndrainedCritical == 0 {
		t.Fatalf("critical undrained not reported: %+v", cs)
	}
	if !strings.Contains(err.Error(), "critical=") {
		t.Fatalf("error should name the critical backlog: %v", err)
	}
}

// 写失败必须计数，并且算进「没写出去」。
func TestSinkFailuresAreVisible(t *testing.T) {
	h := newHarness(t, func(c *Config) {
		c.CloseTimeout = 1 * time.Second
		c.NewSink = func(Stream) logring.Sink { return &failSink{} }
	})

	for i := 0; i < 5; i++ {
		h.p.Critical(Events, "ZT-INC", "i=%d", i)
	}
	err := h.p.Close("disk-full")
	if !errors.Is(err, ErrCloseIncomplete) {
		t.Fatalf("err = %v, want ErrCloseIncomplete", err)
	}
	cs := h.p.Stats().Close
	if cs.WriteFailures == 0 {
		t.Fatalf("WriteFailures = 0, stats = %+v", cs)
	}
	if cs.UndrainedCritical == 0 {
		t.Fatalf("undrained not reported: %+v", cs)
	}
}

// 幂等：重复 Close 返回同一结果，不重复排空。
func TestCloseIsIdempotent(t *testing.T) {
	h := newHarness(t, nil)
	h.p.Event(Events, "X", "one")
	err1 := h.p.Close("first")
	err2 := h.p.Close("second")
	if err1 != nil || err2 != nil {
		t.Fatalf("err1=%v err2=%v", err1, err2)
	}
	if got := h.sink(Events).count(); got != 1 {
		t.Fatalf("lines = %d, want 1 (no duplicate drain)", got)
	}
	if h.p.Stats().Close.Reason != "first" {
		t.Fatalf("reason = %q, want first", h.p.Stats().Close.Reason)
	}
}

// 关闭自述行必须能落盘（含丢弃统计），否则「看起来完整」的问题无法发现。
func TestCloseWritesSelfReport(t *testing.T) {
	h := newHarness(t, nil)
	for i := 0; i < 100; i++ {
		h.p.Event(Datapath, "DP", "i=%d", i)
	}
	if err := h.p.Close("self"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	txt := h.sink(Diag).all()
	if !strings.Contains(txt, "close begin reason=self") || !strings.Contains(txt, "dropped=") {
		t.Fatalf("self report missing:\n%s", txt)
	}
}
