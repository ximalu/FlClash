//go:build cgo

package zerotier

import (
	"strings"
	"sync"
	"testing"
	"time"

	"core/logarchive"
	"core/logpipe"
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

// waitContains 等一行真正落进写端（logpipe 的写是异步的，不能写完立刻断言）。
func waitContains(t *testing.T, m *memSink, want string) string {
	t.Helper()
	deadline := time.Now().Add(2 * time.Second)
	for time.Now().Before(deadline) {
		if s := m.all(); strings.Contains(s, want) {
			return s
		}
		time.Sleep(5 * time.Millisecond)
	}
	return m.all()
}

// settle 给写端一点时间把该落的行落完，用于「不该出现」的断言。
func settle() { time.Sleep(60 * time.Millisecond) }

type fakeSource struct {
	facts  []sendErrFact
	missed uint64
	done   bool
}

func (f *fakeSource) Drain(last *uint64, out []sendErrFact, missed *uint64) int {
	if f.done {
		return 0
	}
	f.done = true
	n := copy(out, f.facts)
	if n > 0 {
		*last += uint64(n)
	}
	if missed != nil {
		*missed += f.missed
	}
	return n
}

type fakeClock struct {
	mu sync.Mutex
	t  time.Time
}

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

func newTestPipe(t *testing.T) (*logpipe.Pipeline, *fakeClock, map[logpipe.Stream]*memSink) {
	t.Helper()
	clk := &fakeClock{t: time.Date(2026, 12, 8, 15, 0, 0, 0, time.UTC)}
	root := t.TempDir()
	sinks := map[logpipe.Stream]*memSink{}
	p, err := logpipe.New(logpipe.Config{
		Layout: logarchive.Layout{
			LiveDir:    root + "/live",
			ArchiveDir: root + "/archive",
			Location:   time.UTC,
		},
		RunID: 1,
		Now:   clk.Now,
		Mono:  clk.Now,
		NewSink: func(s logpipe.Stream) logring.Sink {
			m := &memSink{}
			sinks[s] = m
			return m
		},
		CloseTimeout: time.Second,
	})
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = p.Close("test") })
	return p, clk, sinks
}

// ---- 轮询：失败 → incident ----

func TestPollerOpensIncidentAndClosesOnRealRecovery(t *testing.T) {
	p, clk, sinks := newTestPipe(t)
	src := &fakeSource{facts: []sendErrFact{
		{Seq: 1, FD: 135, Errno: 101, Family: 4, Port: 9994, Addr: "183.10.254.125"},
	}}
	frames := uint64(100)
	sendOK := uint64(10)
	lp := &logPoller{pipe: p, src: src, facts: make([]sendErrFact, 8),
		counters: func() (uint64, uint64) { return sendOK, frames }}

	lp.step() // 第一次只建基线
	for i := 0; i < 3; i++ {
		clk.Add(800 * time.Millisecond)
		p.ObserveSendFailure(101) // 模拟环里持续出现硬失败
	}
	if !strings.Contains(waitContains(t, sinks[logpipe.Events], "reason=SEND_FAILURE"), "reason=SEND_FAILURE") {
		t.Fatalf("incident should open:\n%s", sinks[logpipe.Events].all())
	}

	// 只有 sendto 成功、帧没前进：不得关闭
	sendOK++
	lp.step()
	settle()
	if strings.Contains(sinks[logpipe.Events].all(), "outcome=recovered") {
		t.Fatal("must not claim recovery without frame progress")
	}

	// 帧也前进了：关闭且 recovered
	frames += 5
	sendOK++
	lp.step()
	if !strings.Contains(waitContains(t, sinks[logpipe.Events], "outcome=recovered"), "outcome=recovered") {
		t.Fatalf("should close as recovered:\n%s", sinks[logpipe.Events].all())
	}
}

func TestPollerRecordsSendErrFactIntoRing(t *testing.T) {
	p, _, _ := newTestPipe(t)
	src := &fakeSource{facts: []sendErrFact{
		{Seq: 7, FD: 135, Errno: 101, Family: 4, Port: 9994, Addr: "10.56.58.163"},
	}}
	lp := &logPoller{pipe: p, src: src, facts: make([]sendErrFact, 8),
		counters: func() (uint64, uint64) { return 0, 0 }}
	lp.step()
	if got := p.Stats().Ring.Len; got == 0 {
		t.Fatal("send error fact should go into the deep ring (stderr evidence)")
	}
}

func TestPollerReportsRingOverflow(t *testing.T) {
	p, _, sinks := newTestPipe(t)
	src := &fakeSource{missed: 9}
	lp := &logPoller{pipe: p, src: src, facts: make([]sendErrFact, 8),
		counters: func() (uint64, uint64) { return 0, 0 }}
	lp.step()
	if !strings.Contains(waitContains(t, sinks[logpipe.Events], "senderr ring overflow dropped=9"), "dropped=9") {
		t.Fatalf("overflow must be visible:\n%s", sinks[logpipe.Events].all())
	}
}

// ---- C 环本体 ----

func TestCSendErrRingRoundTrip(t *testing.T) {
	var last uint64
	ztLogDrainSendErrs(&last) // 清空历史

	if !ztLogNoteSendErr4(135, 101, "183.10.254.125", 9994) {
		t.Fatal("note 1 failed")
	}
	if !ztLogNoteSendErr4(136, 1, "10.56.58.163", 4500) {
		t.Fatal("note 2 failed")
	}

	facts, missed := ztLogDrainSendErrs(&last)
	if len(facts) != 2 {
		t.Fatalf("drained %d, want 2 (missed=%d)", len(facts), missed)
	}
	if facts[0].Errno != 101 || facts[0].FD != 135 || facts[0].Port != 9994 || facts[0].Family != 4 {
		t.Fatalf("first entry wrong: %+v", facts[0])
	}
	if facts[0].Addr != "183.10.254.125" {
		t.Fatalf("addr = %q, want 183.10.254.125", facts[0].Addr)
	}
	if facts[1].Errno != 1 || facts[1].FD != 136 || facts[1].Addr != "10.56.58.163" {
		t.Fatalf("second entry wrong: %+v", facts[1])
	}
	// 已消费：再取一次应为空
	if again, _ := ztLogDrainSendErrs(&last); len(again) != 0 {
		t.Fatalf("second drain = %d, want 0", len(again))
	}
}

// ---- rebind / node restart 事实 ----

func TestRebindAndNodeRestartFacts(t *testing.T) {
	p, _, sinks := newTestPipe(t)
	ztLogMu.Lock()
	old := ztLogPipe
	ztLogPipe = p
	ztLogMu.Unlock()
	t.Cleanup(func() {
		ztLogMu.Lock()
		ztLogPipe = old
		ztLogMu.Unlock()
	})

	ztLogRebind("connectivity changed", 466, 467, nil)
	ztLogRebind("watchdog: inbound stalled", 467, 0, errString("rebind UDP port 9994: address already in use"))
	ztLogNodeRestart("watchdog: data plane stalled after socket rebuilds", 3, 4, nil)

	txt := waitContains(t, sinks[logpipe.Events], "restart-ok")
	for _, want := range []string{
		`rebind-ok reason="connectivity changed" prevGen=466 newGen=467`,
		`rebind-failed reason="watchdog: inbound stalled" prevGen=467`,
		`restart-ok reason="watchdog: data plane stalled after socket rebuilds" prevGen=3 newGen=4`,
	} {
		if !strings.Contains(txt, want) {
			t.Fatalf("missing %q in:\n%s", want, txt)
		}
	}
	settle()
	txt = sinks[logpipe.Events].all()
	// 看门狗动作必须开段（两个 watchdog 动作 → 同一个 id：不因重建而拆段）
	if got := strings.Count(txt, "[ZT-INC] open"); got != 1 {
		t.Fatalf("open lines = %d, want 1 (watchdog actions belong to one incident):\n%s", got, txt)
	}
	if !strings.Contains(txt, "reason=WATCHDOG_ACTION") {
		t.Fatalf("incident reason should be WATCHDOG_ACTION:\n%s", txt)
	}
}

type errString string

func (e errString) Error() string { return string(e) }
