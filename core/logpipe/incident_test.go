package logpipe

import (
	"strings"
	"testing"
	"time"

	"core/logincident"
)

func failStreak(h *harness, n int, step time.Duration) {
	for i := 0; i < n; i++ {
		h.p.ObserveSendFailure(logincident.ErrnoENETUNREACH)
		h.clock.Add(step)
	}
}

func fastIncidentConfig(c *Config) {
	c.Incident = logincident.Config{MinFailures: 3, MinDuration: 2 * time.Second}
}

// firstFail 必须能对应到实际首次失败事件：两行里的单调时间必须相等。
func TestFirstFailMatchesOpenLine(t *testing.T) {
	h := newHarness(t, fastIncidentConfig)
	failStreak(h, 4, 700*time.Millisecond) // t0, +0.7s, +1.4s, +2.1s → 第 4 次开段
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	txt := h.sink(Events).all()
	ff := field(txt, "[ZT-INC] first-fail", "mono=")
	op := field(txt, "[ZT-INC] open", "firstFailMono=")
	if ff == "" || op == "" {
		t.Fatalf("missing lines:\n%s", txt)
	}
	if ff != op {
		t.Fatalf("first-fail mono=%s vs open firstFailMono=%s — must be the same instant", ff, op)
	}
	if !strings.Contains(txt, "reason=SEND_FAILURE") {
		t.Fatalf("open line missing reason:\n%s", txt)
	}
	if !strings.Contains(txt, "i=1") {
		t.Fatalf("line meta must carry incident id:\n%s", txt)
	}
}

// 跨 socketGen / nodeGen 的同一场故障不得拆段。
func TestIncidentNotSplitAcrossGens(t *testing.T) {
	var sg, ng uint64 = 1, 1
	h := newHarness(t, func(c *Config) {
		fastIncidentConfig(c)
		c.Gens = func() (uint64, uint64) { return sg, ng }
	})
	failStreak(h, 4, 700*time.Millisecond)
	sg = 2 // 期间重建了 socket
	failStreak(h, 4, 700*time.Millisecond)
	ng = 2 // 期间又重建了 node
	failStreak(h, 2, 700*time.Millisecond)
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	txt := h.sink(Events).all()
	if got := strings.Count(txt, "[ZT-INC] open"); got != 1 {
		t.Fatalf("open lines = %d, want exactly 1 (same fault must not be split):\n%s", got, txt)
	}
	if !strings.Contains(txt, "s=2") || !strings.Contains(txt, "n=2") {
		t.Fatalf("later lines should carry the new gens:\n%s", txt)
	}
}

// 恢复后新故障必须拿新 id，且结局是 recovered。
func TestRecoverThenNewIncidentGetsNewID(t *testing.T) {
	h := newHarness(t, fastIncidentConfig)
	failStreak(h, 4, 700*time.Millisecond)
	if d := h.p.ObserveSendSuccess(true); !d.Closed {
		t.Fatalf("should close as recovered, got %+v", d)
	}
	failStreak(h, 4, 700*time.Millisecond)
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	txt := h.sink(Events).all()
	if !strings.Contains(txt, "close id=1 outcome=recovered") {
		t.Fatalf("missing recovered close:\n%s", txt)
	}
	if !strings.Contains(txt, "open id=2") {
		t.Fatalf("second incident should open with id=2:\n%s", txt)
	}
}

// 只成功、没有 dnat 前进：不得关段（防假恢复）。
func TestSendSuccessWithoutDataDoesNotClose(t *testing.T) {
	h := newHarness(t, fastIncidentConfig)
	failStreak(h, 4, 700*time.Millisecond)
	if d := h.p.ObserveSendSuccess(false); d.Closed {
		t.Fatalf("must not close without dnat progress: %+v", d)
	}
	if !h.p.IncidentSnapshot().Open {
		t.Fatal("incident should still be open")
	}
	if err := h.p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	if strings.Contains(h.sink(Events).all(), "outcome=recovered") {
		t.Fatal("must not claim recovery")
	}
}

// 关闭时未结束的段只能是 UNCONFIRMED_END。
func TestCloseMarksIncidentUnconfirmed(t *testing.T) {
	h := newHarness(t, fastIncidentConfig)
	failStreak(h, 4, 700*time.Millisecond)
	if err := h.p.Close("vpn-stop"); err != nil {
		t.Fatalf("Close: %v", err)
	}
	txt := h.sink(Events).all()
	if !strings.Contains(txt, "close id=1 outcome=unconfirmed_end") {
		t.Fatalf("missing unconfirmed close:\n%s", txt)
	}
	if !strings.Contains(txt, "reason=vpn-stop") {
		t.Fatalf("close line should carry the reason:\n%s", txt)
	}
}

// field 从含 marker 的那一行里取 key 后面的值。
func field(text, marker, key string) string {
	for _, line := range strings.Split(text, "\n") {
		if !strings.Contains(line, marker) {
			continue
		}
		i := strings.Index(line, key)
		if i < 0 {
			return ""
		}
		rest := line[i+len(key):]
		if j := strings.IndexAny(rest, " \n"); j >= 0 {
			rest = rest[:j]
		}
		return rest
	}
	return ""
}
