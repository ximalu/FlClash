package logring

import (
	"testing"
	"time"
)

var t0 = time.Unix(1796700000, 0)

func TestLimiterFirstChangeImmediate(t *testing.T) {
	l := NewLimiter()
	if e, ok := l.Offer("pick", "wifi", t0); !ok || e.Merged != 0 {
		t.Fatalf("first offer should emit immediately, got ok=%v %+v", ok, e)
	}
}

func TestLimiterRepeatIsRateLimited(t *testing.T) {
	l := NewLimiter()
	if _, ok := l.Offer("sendto", "ENETUNREACH", t0); !ok {
		t.Fatal("first should emit")
	}
	if _, ok := l.Offer("sendto", "ENETUNREACH", t0.Add(1*time.Second)); ok {
		t.Fatal("repeat inside MinGap must be suppressed")
	}
	if _, ok := l.Offer("sendto", "ENETUNREACH", t0.Add(6*time.Second)); !ok {
		t.Fatal("repeat after MinGap must be emitted (long fault must not go silent)")
	}
}

func TestLimiterSingleChangeBecomesPendingThenEmits(t *testing.T) {
	l := NewLimiter()
	l.Offer("pick", "wifi", t0)
	if _, ok := l.Offer("pick", "cellular", t0.Add(1*time.Second)); ok {
		t.Fatal("change inside MinGap must not bypass the limiter")
	}
	if out := l.Flush(t0.Add(5 * time.Second)); len(out) != 0 {
		t.Fatalf("not stable yet, got %+v", out)
	}
	out := l.Flush(t0.Add(20 * time.Second))
	if len(out) != 1 || out[0].Value != "cellular" || out[0].Merged != 0 {
		t.Fatalf("want one emit of final state, got %+v", out)
	}
}

// 核心回归：状态在 A/B 之间反复抖动时，不能靠“变化”绕过限流。
func TestLimiterFlappingIsMerged(t *testing.T) {
	l := NewLimiter()
	emits := 0
	l.Offer("pick", "A", t0) // 首次：立即
	emits++

	// 1s 后开始抖动：200 次，每 50ms 一次，共 10s；期间每 0.5s 刷一次。
	start := t0.Add(1 * time.Second)
	for i := 0; i < 200; i++ {
		now := start.Add(time.Duration(i) * 50 * time.Millisecond)
		val := "A"
		if i%2 == 0 {
			val = "B"
		}
		if _, ok := l.Offer("pick", val, now); ok {
			emits++
		}
		if i%10 == 0 {
			emits += len(l.Flush(now))
		}
	}
	if emits != 1 {
		t.Fatalf("flapping produced %d emissions, want exactly 1 (only the first change)", emits)
	}

	// 抖动停止 15s 后：补一条带合并计数的末态。
	stable := start.Add(10*time.Second + 15*time.Second)
	out := l.Flush(stable)
	if len(out) != 1 {
		t.Fatalf("want exactly one merged emit after flapping settles, got %+v", out)
	}
	if out[0].Merged < 150 {
		t.Fatalf("merged=%d, want >=150 (need the count of swallowed changes)", out[0].Merged)
	}
}

// 从不停下的抖动：靠 MaxHold 定期落地一条，且总量有界。
func TestLimiterMaxHoldBoundsEmissions(t *testing.T) {
	l := NewLimiter()
	l.Offer("pick", "A", t0)
	emits := 1
	for i := 1; i <= 90; i++ {
		now := t0.Add(time.Duration(i) * time.Second)
		val := "A"
		if i%2 == 0 {
			val = "B"
		}
		if _, ok := l.Offer("pick", val, now); ok {
			emits++
		}
		emits += len(l.Flush(now))
	}
	// 90s / MaxHold(30s) = 3，留一点边界余量。
	if emits > 5 {
		t.Fatalf("90s of permanent flapping produced %d emissions, want <=5", emits)
	}
	if emits < 2 {
		t.Fatalf("emissions=%d, MaxHold should have delivered at least one merged line", emits)
	}
}

func TestLimiterPendingRespectsMinGap(t *testing.T) {
	l := NewLimiter()
	l.Offer("pick", "A", t0)
	l.Offer("pick", "B", t0.Add(1*time.Second))
	// t+11s：已稳定（距最后变化 10s），但仍需满足距上次输出 >= MinGap → 11s 够。
	if out := l.Flush(t0.Add(11 * time.Second)); len(out) != 1 {
		t.Fatalf("want emit at +11s, got %+v", out)
	}
}

func TestLimiterCategoriesIndependent(t *testing.T) {
	l := NewLimiter()
	if _, ok := l.Offer("pick", "A", t0); !ok {
		t.Fatal("pick first should emit")
	}
	if _, ok := l.Offer("sendto", "ENETUNREACH", t0); !ok {
		t.Fatal("sendto must not be blocked by another category's gap")
	}
}

func TestLimiterFlapStormTotalBounded(t *testing.T) {
	l := NewLimiter()
	emits := 0
	l.Offer("pick", "A", t0)
	emits++
	for i := 0; i < 10000; i++ {
		now := t0.Add(time.Duration(i) * 10 * time.Millisecond)
		val := "A"
		if i%2 == 1 {
			val = "B"
		}
		if _, ok := l.Offer("pick", val, now); ok {
			emits++
		}
		emits += len(l.Flush(now))
	}
	// 100s 窗口内最多 ~100/5 = 20 条；即使算上边界也不应失控。
	if emits > 25 {
		t.Fatalf("10000 flips produced %d emissions, want bounded (<=25)", emits)
	}
}
