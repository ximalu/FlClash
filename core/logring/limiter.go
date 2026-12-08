package logring

import (
	"sort"
	"sync"
	"time"
)

// Limiter 是「每类别最小间隔 + 抖动合并」限流器。
//
// 为什么不能只做「状态变化立即记录」：选网结果或 errno 在 A/B 之间反复时，
// 每次变化都能绕过常规限流，极端情况下仍然把环填满 —— 日志系统反过来成了
// 新的高频负载。所以规则改成：
//
//   - 第一次变化（距上次输出 >= MinGap）立即输出；
//   - 离得太近的变化进入 pending，同一类别的中间变化只计数、不输出；
//   - pending 稳定 StableWindow 后、或最长等待 MaxHold 到期，输出一条「末态 +
//     被合并的变化次数」，且仍需满足 MinGap；
//   - 值未变化时按 MinGap 周期性复述（否则长期故障会变成沉默）。
//
// 硬保证：同一类别每 MinGap 最多输出一条，与上游事件速率无关。
type Limiter struct {
	mu           sync.Mutex
	minGap       time.Duration
	stableWindow time.Duration
	maxHold      time.Duration
	cats         map[string]*catState
}

type catState struct {
	lastValue string
	lastEmit  time.Time

	pending     bool
	pValue      string
	pSince      time.Time // 本轮 pending 的起始（首条被合并的变化）
	pLastChange time.Time // 最近一次变化（稳定窗口从这算）
	pChanges    int       // 包含首个变化在内的变化次数
}

// Emit 是一条待输出记录。Merged 是被合并掉的变化次数（0 = 无合并）。
type Emit struct {
	Category string
	Value    string
	Merged   int
	Since    time.Time
}

// 默认参数（规格 §3）：最小间隔 5s、10s 内无新变化视为稳定、最长等 30s。
const (
	defaultMinGap       = 5 * time.Second
	defaultStableWindow = 10 * time.Second
	defaultMaxHold      = 30 * time.Second
)

// NewLimiter 用默认参数创建限流器。
func NewLimiter() *Limiter {
	return NewLimiterWith(defaultMinGap, defaultStableWindow, defaultMaxHold)
}

// NewLimiterWith 允许测试注入更短的时间窗口。
func NewLimiterWith(minGap, stableWindow, maxHold time.Duration) *Limiter {
	if minGap <= 0 {
		minGap = defaultMinGap
	}
	if stableWindow <= 0 {
		stableWindow = defaultStableWindow
	}
	if maxHold <= 0 {
		maxHold = defaultMaxHold
	}
	return &Limiter{
		minGap:       minGap,
		stableWindow: stableWindow,
		maxHold:      maxHold,
		cats:         make(map[string]*catState),
	}
}

// Offer 提交一条候选记录；返回 true 表示应立即输出。
func (l *Limiter) Offer(cat, value string, now time.Time) (Emit, bool) {
	l.mu.Lock()
	st := l.cats[cat]
	if st == nil {
		st = &catState{}
		l.cats[cat] = st
	}
	defer l.mu.Unlock()

	if st.pending {
		st.pLastChange = now
		if value == st.pValue {
			// 抖回末态：变化发生了但末态没变，只更新稳定时钟。
			return Emit{}, false
		}
		st.pValue = value
		st.pChanges++
		return Emit{}, false
	}

	if value == st.lastValue {
		// 值未变：按 MinGap 周期性复述。
		if now.Sub(st.lastEmit) >= l.minGap {
			st.lastEmit = now
			return Emit{Category: cat, Value: value, Since: now}, true
		}
		return Emit{}, false
	}

	if now.Sub(st.lastEmit) >= l.minGap {
		st.lastValue = value
		st.lastEmit = now
		return Emit{Category: cat, Value: value, Since: now}, true
	}

	// 变化太快：只记 pending，不输出。
	st.pending = true
	st.pValue = value
	st.pSince = now
	st.pLastChange = now
	st.pChanges = 1
	return Emit{}, false
}

// Flush 返回已经可以落地的 pending 记录（稳定或超时），按类别名排序保证确定性。
// 调用方应当在写管道自己的 tick 里周期调用（建议 200ms，与 MinGap 无关）。
func (l *Limiter) Flush(now time.Time) []Emit {
	l.mu.Lock()
	defer l.mu.Unlock()
	if len(l.cats) == 0 {
		return nil
	}
	names := make([]string, 0, len(l.cats))
	for name := range l.cats {
		names = append(names, name)
	}
	sort.Strings(names)
	var out []Emit
	for _, name := range names {
		st := l.cats[name]
		if !st.pending {
			continue
		}
		stable := now.Sub(st.pLastChange) >= l.stableWindow
		held := now.Sub(st.pSince) >= l.maxHold
		if !stable && !held {
			continue
		}
		if now.Sub(st.lastEmit) < l.minGap {
			continue // 保持硬最小间隔，即使稳定/超时也要等
		}
		out = append(out, Emit{
			Category: name,
			Value:    st.pValue,
			Merged:   st.pChanges - 1,
			Since:    st.pSince,
		})
		st.lastValue = st.pValue
		st.lastEmit = now
		st.pending = false
		st.pChanges = 0
	}
	return out
}

// PendingCount 返回当前处于合并中的类别数（诊断用）。
func (l *Limiter) PendingCount() int {
	l.mu.Lock()
	defer l.mu.Unlock()
	n := 0
	for _, st := range l.cats {
		if st.pending {
			n++
		}
	}
	return n
}
