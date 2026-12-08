package logincident

import (
	"testing"
	"time"
)

var t0 = time.Unix(1796700000, 0)

func at(ms int) time.Time { return t0.Add(time.Duration(ms) * time.Millisecond) }

// 高频失败但持续时间不够：不能开段（评审指出的原规则缺陷）。
func TestHighRateFailuresNeedDuration(t *testing.T) {
	m := New(1, DefaultConfig())
	opened := 0
	for i := 0; i < 50; i++ {
		if d := m.ObserveSendFailure(ErrnoENETUNREACH, at(i*2)); d.Opened { // 100ms 内 50 次
			opened++
		}
	}
	if opened != 0 {
		t.Fatalf("opened %d incidents within 100ms, want 0 (duration gate)", opened)
	}
	if s := m.Snapshot(); s.Open || s.FailStreak != 50 {
		t.Fatalf("snapshot = %+v", s)
	}
}

// 首次失败立即报，但门槛到才开段，且起点要回溯到首败。
func TestOpenAfterThresholdAndBackfillFirstFail(t *testing.T) {
	m := New(1, DefaultConfig())
	d := m.ObserveSendFailure(ErrnoENETUNREACH, at(0))
	if !d.FirstFailure || d.Opened {
		t.Fatalf("first decision = %+v, want FirstFailure only", d)
	}
	var open Decision
	for _, ms := range []int{200, 400, 900, 1400, 1999, 2001} {
		if dd := m.ObserveSendFailure(ErrnoENETUNREACH, at(ms)); dd.Opened {
			open = dd
			break
		}
	}
	if !open.Opened {
		t.Fatal("incident should open after >=2s of continuous failure")
	}
	if open.Reason != ReasonSendFailure {
		t.Fatalf("reason = %q", open.Reason)
	}
	if !open.FirstFailMono.Equal(at(0)) {
		t.Fatalf("firstFail = %v, want backfilled to t0", open.FirstFailMono)
	}
	if open.IncidentID != 1 {
		t.Fatalf("id = %d, want 1", open.IncidentID)
	}
}

// 短暂抖动（1.5 s 内恢复）：不开段，只保留首败事实。
func TestShortFlapDoesNotOpen(t *testing.T) {
	m := New(1, DefaultConfig())
	m.ObserveSendFailure(ErrnoENETUNREACH, at(0))
	m.ObserveSendFailure(ErrnoENETUNREACH, at(300))
	m.ObserveSendFailure(ErrnoEPERM, at(700))
	if d := m.ObserveSendSuccess(true, at(1500)); d.Closed {
		t.Fatalf("nothing to close, got %+v", d)
	}
	if s := m.Snapshot(); s.Open || s.FailStreak != 0 {
		t.Fatalf("streak must reset on success: %+v", s)
	}
}

func TestWatchdogActionOpensAndBackfills(t *testing.T) {
	m := New(1, DefaultConfig())
	m.ObserveSendFailure(ErrnoENETUNREACH, at(0)) // 首败已落盘，但未达门槛
	d := m.ObserveWatchdogAction("socket-rebuild", at(500))
	if !d.Opened || d.Reason != ReasonWatchdogAction {
		t.Fatalf("decision = %+v", d)
	}
	if !d.FirstFailMono.Equal(at(0)) {
		t.Fatalf("firstFail = %v, want t0 (streak start)", d.FirstFailMono)
	}
	// 再次动作不得重复开段。
	if again := m.ObserveWatchdogAction("node-restart", at(900)); again.Opened {
		t.Fatalf("second action opened another incident: %+v", again)
	}
}

// 结束必须“发送成功 + 接收前进”；只成功不得关闭（防假恢复）。
func TestNoCloseWithoutDnatProgress(t *testing.T) {
	m := New(1, Config{MinFailures: 2, MinDuration: 100 * time.Millisecond})
	m.ObserveSendFailure(ErrnoENETUNREACH, at(0))
	if d := m.ObserveSendFailure(ErrnoENETUNREACH, at(200)); !d.Opened {
		t.Fatal("setup: incident should be open")
	}
	if d := m.ObserveSendSuccess(false, at(400)); d.Closed {
		t.Fatalf("must not close on send-only recovery: %+v", d)
	}
	if s := m.Snapshot(); !s.Open {
		t.Fatal("incident should still be open")
	}
	d := m.ObserveSendSuccess(true, at(1000))
	if !d.Closed || d.Outcome != OutcomeRecovered {
		t.Fatalf("decision = %+v", d)
	}
	// 时长从**首败**起算（不是从开段时刻），所以是 1s 而不是 800ms。
	if d.Duration != time.Second {
		t.Fatalf("duration = %v, want 1s (from first failure)", d.Duration)
	}
}

// socket 重建不结束段：同一次故障过程只应有一个 id。
func TestRebuildDoesNotSplitIncident(t *testing.T) {
	m := New(1, Config{MinFailures: 2, MinDuration: 100 * time.Millisecond})
	m.ObserveSendFailure(ErrnoENETUNREACH, at(0))
	open := m.ObserveSendFailure(ErrnoENETUNREACH, at(200))
	if !open.Opened {
		t.Fatal("setup failed")
	}
	for _, ms := range []int{300, 600, 1200} {
		d := m.ObserveWatchdogAction("socket-rebuild", at(ms))
		if d.Closed {
			t.Fatalf("watchdog action closed the incident: %+v", d)
		}
		if d.Opened {
			t.Fatalf("watchdog action opened a second incident: %+v", d)
		}
	}
	if s := m.Snapshot(); s.IncidentID != open.IncidentID || !s.Open {
		t.Fatalf("snapshot = %+v", s)
	}
}

func TestCloseUnconfirmed(t *testing.T) {
	m := New(1, Config{MinFailures: 2, MinDuration: 50 * time.Millisecond})
	m.ObserveSendFailure(ErrnoENETUNREACH, at(0))
	m.ObserveSendFailure(ErrnoENETUNREACH, at(100))
	d := m.Close("vpn-stop", at(5000))
	if !d.Closed || d.Outcome != OutcomeUnconfirmed {
		t.Fatalf("decision = %+v", d)
	}
	if d.Duration != 5*time.Second {
		t.Fatalf("duration = %v", d.Duration)
	}
	if m.Snapshot().Open {
		t.Fatal("must be closed")
	}
}

func TestNewIncidentGetsNewID(t *testing.T) {
	m := New(1, Config{MinFailures: 2, MinDuration: 50 * time.Millisecond})
	m.ObserveSendFailure(ErrnoENETUNREACH, at(0))
	first := m.ObserveSendFailure(ErrnoENETUNREACH, at(100))
	m.ObserveSendSuccess(true, at(200))

	m.ObserveSendFailure(ErrnoENETUNREACH, at(300))
	second := m.ObserveSendFailure(ErrnoENETUNREACH, at(500))
	if !second.Opened {
		t.Fatal("second incident should open")
	}
	if second.IncidentID == first.IncidentID {
		t.Fatalf("ids must differ: %d / %d", first.IncidentID, second.IncidentID)
	}
	c := m.Snapshot().Counters
	if c.Opened != 2 || c.Recovered != 1 {
		t.Fatalf("counters = %+v", c)
	}
}

// 不跨 runId：新实例的 id 从 1 重新计，不继承旧段。
func TestMachinesDoNotShareState(t *testing.T) {
	a := New(1, Config{MinFailures: 2, MinDuration: 50 * time.Millisecond})
	a.ObserveSendFailure(ErrnoENETUNREACH, at(0))
	a.ObserveSendFailure(ErrnoENETUNREACH, at(100))
	a.Close("vpn-stop", at(200))

	b := New(2, Config{MinFailures: 2, MinDuration: 50 * time.Millisecond})
	b.ObserveSendFailure(ErrnoENETUNREACH, at(0))
	d := b.ObserveSendFailure(ErrnoENETUNREACH, at(100))
	if !d.Opened || d.IncidentID != 1 {
		t.Fatalf("new run should start at id 1: %+v", d)
	}
}

// EAGAIN / ENOBUFS 是拥塞，不是不可用：不得开段、不得计数。
func TestCongestionErrnoIgnored(t *testing.T) {
	m := New(1, DefaultConfig())
	for i := 0; i < 100; i++ {
		if d := m.ObserveSendFailure(11 /* EAGAIN */, at(i*10)); d.FirstFailure || d.Opened {
			t.Fatalf("EAGAIN must be ignored: %+v", d)
		}
	}
	if s := m.Snapshot(); s.Open || s.FailStreak != 0 {
		t.Fatalf("snapshot = %+v", s)
	}
}
