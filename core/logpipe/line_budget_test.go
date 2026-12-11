package logpipe

import (
	"strings"
	"testing"
)

// diag / app-diag 的正文是一整条 JSON，不能被 240 B 截断：
// 截断在解析侧表现为「字段缺失」，比报错更难发现。
func TestDiagLineKeepsLongJSON(t *testing.T) {
	h := newHarness(t, nil)
	pad := strings.Repeat("x", 3000)
	if !h.p.Event(Diag, "ZT-DIAG", `{"pad":"%s"}`, pad) {
		t.Fatal("Event rejected")
	}
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	got := h.sink(Diag).all()
	if !strings.Contains(got, pad) {
		t.Fatalf("diag line truncated: got %d bytes, want pad of %d", len(got), len(pad))
	}
}

// 事件流仍然是紧凑行（240 B 预算），避免一次改动把所有流放大 16 倍。
func TestEventLineStaysCompact(t *testing.T) {
	h := newHarness(t, nil)
	pad := strings.Repeat("y", 1000)
	h.p.Event(Events, "ZT", "pad=%s", pad)
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	if got := h.sink(Events).all(); len(got) > 400 {
		t.Fatalf("event line should stay compact, got %d bytes", len(got))
	}
}

// 每流自增行号：缺号即真的丢过行，不靠时间间隔猜。
func TestStreamLinesCarrySeq(t *testing.T) {
	h := newHarness(t, nil)
	h.p.Event(Events, "ZT", "first")
	h.p.Event(Events, "ZT", "second")
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	got := h.sink(Events).all()
	if !strings.Contains(got, "q=1") || !strings.Contains(got, "q=2") {
		t.Fatalf("missing per-stream seq:\n%s", got)
	}
}
