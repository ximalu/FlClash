// Package logincident 实现「故障过程（incident）」的状态机：把零散的事实事件
// 组织成一段可回溯的事故（规格 v3 §2.3）。
//
// 与日志的关系：事件是事实记录，incident 是对一组相关事实的组织。一个 incident
// 可含多个事件、跨多个 socketGen / nodeGen；它不替代事件，只给事件打上同一个 id。
//
// 为什么单独成包：纯逻辑，时间、errno、动作全部由调用方注入 —— Linux 上
// go test 毫秒级跑完全部窗口场景，不需要真机、不需要等 4 小时。
//
// 三条容易写错、这里写死的约束：
//  1. 首次失败立即落盘：2 s 门槛要等，证据不能等。达门槛后由调用方补一行
//     open … firstFail=<首败时刻>，不回改已落盘的行（追加写无法回溯编辑）。
//  2. 结束必须“发送成功 + 业务接收前进”：单看 sendto 成功只是本地调用成功，
//     不能证明端到端恢复（防假恢复）。
//  3. socketGen 变化不结束 incident：否则一次故障经多次重建会被切成互不
//     相关的小段；incident 是故障过程，不是 socket 生命周期。
package logincident

import "time"

// Reason 是 incident 的起始原因。分析时二者不能混：一个是“观察到业务失败”，
// 一个是“引擎主动采取了自愈措施”。
type Reason string

const (
	ReasonSendFailure    Reason = "SEND_FAILURE"
	ReasonWatchdogAction Reason = "WATCHDOG_ACTION"
)

// Outcome 是 incident 的结局（三态）。
type Outcome int

const (
	OutcomeNone Outcome = iota
	OutcomeRecovered
	OutcomeUnconfirmed
)

// Android 与 Linux 的 errno 编号一致；这里只关心“不可达/无权限”两类。
const (
	ErrnoNone        = 0
	ErrnoEPERM       = 1
	ErrnoENETUNREACH = 101
)

// ErrnoCountsAsUnavailable 判定一个 errno 是否属于「这个 socket 现在发不出去」。
// 只收 ENETUNREACH / EPERM：EAGAIN、ENOBUFS 是拥塞，不是不可用，不计入 streak。
func ErrnoCountsAsUnavailable(errno int) bool {
	return errno == ErrnoENETUNREACH || errno == ErrnoEPERM
}

// Config 是门槛参数（常量，不做设置项）。
type Config struct {
	MinFailures int           // 默认 3
	MinDuration time.Duration // 默认 2 s：高频发送时 100 ms 就能凑够 3 次
}

// DefaultConfig 返回规格里的默认门槛。
func DefaultConfig() Config {
	return Config{MinFailures: 3, MinDuration: 2 * time.Second}
}

// Decision 告诉调用方“这一下需要写什么日志”。零值 = 什么都不用写。
type Decision struct {
	FirstFailure bool // 写 S2 首败行（i=0），立即
	Opened       bool // 写 open id= reason= firstFail= 声明行
	Closed       bool // 写 close id= outcome= duration= 声明行

	IncidentID    uint32
	Reason        Reason
	Outcome       Outcome
	FirstFailMono time.Time // 回溯起点（单调时钟）
	Duration      time.Duration
}

// Counters 是自述统计（进诊断包 header）。
type Counters struct {
	Opened      uint64
	Recovered   uint64
	Unconfirmed uint64
	SendStreaks uint64 // 达到门槛的失败连续段数（含未开段的）
}

// Snapshot 是当前状态快照。
type Snapshot struct {
	Open       bool
	IncidentID uint32
	Reason     Reason
	SinceMono  time.Time
	FailStreak int
	FirstFail  time.Time
	RunID      uint16
	Counters   Counters
}

type incident struct {
	id      uint32
	reason  Reason
	since   time.Time // 计时起点（SEND_FAILURE 时为首败时刻）
	firstAt time.Time // 回溯起点，写进 open 行
}

// Machine 是单个 VPN 运行实例（runId）的 incident 状态机。
// 不跨 runId：VPN 重开必须新建一个 Machine。
type Machine struct {
	cfg       Config
	runID     uint16
	idSeq     uint32
	cur       *incident
	failCount int
	failStart time.Time
	counters  Counters
}

// New 创建一个状态机；cfg 零值时用 DefaultConfig。
func New(runID uint16, cfg Config) *Machine {
	if cfg.MinFailures <= 0 {
		cfg.MinFailures = 3
	}
	if cfg.MinDuration <= 0 {
		cfg.MinDuration = 2 * time.Second
	}
	return &Machine{cfg: cfg, runID: runID}
}

// ObserveSendFailure 在 sendto 返回 ENETUNREACH / EPERM 后调用。
func (m *Machine) ObserveSendFailure(errno int, mono time.Time) Decision {
	if !ErrnoCountsAsUnavailable(errno) {
		return Decision{}
	}
	first := false
	if m.failCount == 0 {
		m.failStart = mono
		first = true
	}
	m.failCount++

	d := Decision{FirstFailure: first}
	if m.cur != nil {
		d.IncidentID = m.cur.id
		return d
	}
	if m.failCount < m.cfg.MinFailures || mono.Sub(m.failStart) < m.cfg.MinDuration {
		return d
	}
	m.counters.SendStreaks++
	m.open(ReasonSendFailure, m.failStart)
	d.IncidentID = m.cur.id
	d.Opened = true
	d.Reason = ReasonSendFailure
	d.FirstFailMono = m.failStart
	return d
}

// ObserveSendSuccess 在 sendto 成功后调用。
// dnatAdvanced = 同一窗口内业务接收计数确实前进（否则不能声称恢复）。
func (m *Machine) ObserveSendSuccess(dnatAdvanced bool, mono time.Time) Decision {
	m.failCount = 0
	m.failStart = time.Time{}
	if m.cur == nil || !dnatAdvanced {
		return Decision{}
	}
	d := Decision{
		Closed:        true,
		IncidentID:    m.cur.id,
		Reason:        m.cur.reason,
		Outcome:       OutcomeRecovered,
		FirstFailMono: m.cur.firstAt,
		Duration:      mono.Sub(m.cur.since),
	}
	m.cur = nil
	m.counters.Recovered++
	return d
}

// ObserveWatchdogAction 在引擎实际执行了判死/恢复动作（socket 重建 /
// node 重建 / peer 路径复位）后调用。
//
// 仅检查、仅告警（例如每 60 s 的 "still one-way"）不得调用本方法，
// 否则会把“观察”记成“动作”，两类证据就混了。
func (m *Machine) ObserveWatchdogAction(kind string, mono time.Time) Decision {
	_ = kind // 具体类型由调用方写进自己的事件行，这里只负责开段
	if m.cur != nil {
		return Decision{IncidentID: m.cur.id}
	}
	since := mono
	if m.failCount > 0 && !m.failStart.IsZero() {
		since = m.failStart // 已有失败 streak：起点回溯到首败
	}
	m.open(ReasonWatchdogAction, since)
	return Decision{
		Opened:        true,
		IncidentID:    m.cur.id,
		Reason:        ReasonWatchdogAction,
		FirstFailMono: since,
	}
}

// Close 在观察中断时收尾（VPN 停止 / 进程退出 / runId 变化）。
// 结论只能是 UNCONFIRMED_END —— 没看到恢复就不能声称恢复。
func (m *Machine) Close(reason string, mono time.Time) Decision {
	_ = reason
	if m.cur == nil {
		return Decision{}
	}
	d := Decision{
		Closed:        true,
		IncidentID:    m.cur.id,
		Reason:        m.cur.reason,
		Outcome:       OutcomeUnconfirmed,
		FirstFailMono: m.cur.firstAt,
		Duration:      mono.Sub(m.cur.since),
	}
	m.cur = nil
	m.counters.Unconfirmed++
	return d
}

func (m *Machine) open(reason Reason, since time.Time) {
	m.idSeq++
	m.cur = &incident{id: m.idSeq, reason: reason, since: since, firstAt: since}
	m.counters.Opened++
}

// Snapshot 返回当前状态（不改变状态）。
func (m *Machine) Snapshot() Snapshot {
	s := Snapshot{
		RunID:      m.runID,
		FailStreak: m.failCount,
		FirstFail:  m.failStart,
		Counters:   m.counters,
	}
	if m.cur != nil {
		s.Open = true
		s.IncidentID = m.cur.id
		s.Reason = m.cur.reason
		s.SinceMono = m.cur.since
	}
	return s
}
