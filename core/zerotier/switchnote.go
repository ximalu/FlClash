package zerotier

// 换网场次观测（T2 观测补丁，2026-11-28；只记录，不改变任何行为）。
//
// 要判的是什么：
//   H1「过渡窗口绑错网络」—— 每次 rebind 实际绑到的是哪张网
//      （wifi(losing) / cellular(validated)），以及 bindFailures 在这一次换网里
//      有没有增长。旧实现里首绑成功完全不可见（只在 attempt>1 时打一行，而且
//      只在 Kotlin 日志里），所以 H1 既不能证实也不能证伪。
//   H2/H3 的分离**不靠**这里，靠 peerRx 摘要（engine.PeerRxDigest）。
//
// 为什么 Go 侧要存一份 Kotlin 的状态：net=validated/losing 只有
// ConnectivityManager 的 NetworkCapabilities 知道（PhysicalNetworkTracker），
// Go 侧看不到；而 datapath 摘要、rebind 行、[ZT-SWITCH] 场次摘要都在 Go 侧生成。
// Kotlin 每次 detect/bind 通过 core 的 ztNetState 方法把状态推上来，这里只做
// 「存起来 + 拼一行」。推送失败、迟到都不影响任何判定 —— 这些字段只出现在日志里。
//
// 场次（session）：detect（Kotlin 选网变化）→ bind（每次新 socket 的绑定结果）
// → rebind（Go 换 fd）→ 首个 dnat 增量。窗口内出现首个 dnat 立刻写一行
// [ZT-SWITCH]；窗口到期仍无 dnat 也写一行（那就是「没恢复」）。
// 「+Nms」都以场次起点（第一次 detect 或 rebind）为 0。

import (
	"fmt"
	"sync"
	"time"
)

const (
	// switchWindow 换网观测窗口：窗口内 datapath 摘要按 1 s 采样（平时 10 s）。
	// 300 s：刻意为跨过 ZT 自身 243 s（ZT_PEER_PATH_EXPIRATION）判决点，
	// 让首次 DNAT 的观测不被判决前状态截断（旧值 120 s 覆盖不到判决点，见 2026-11-29 分析）。
	switchWindow = 300 * time.Second
	// switchActiveTTL 场次最长寿命：超过就丢弃，避免一个陈旧场次吃掉下一次换网。
	switchActiveTTL = 10 * time.Minute
)

type appNetState struct {
	desc     string
	failures int
	lastErr  string
	at       time.Time
}

var (
	appNetMu   sync.Mutex
	appNetLast appNetState

	switchMu     sync.Mutex
	switchActive *switchRec
)

type switchRec struct {
	startedAt time.Time
	detectAt  time.Time
	detectNet string
	bindAt    time.Time
	bindNote  string
	bindCount int
	rebindAt  time.Time
	rebindGen uint64
	baseSet   bool
	dnatBase  uint64
	dnatAt    time.Time
	emitted   bool
}

// NoteAppNetState 接收 Kotlin 推上来的观测状态（core 方法 ztNetState）。
// kind = "detect"（PhysicalNetworkTracker 选网变化）或 "bind"（一次 bindSocket 结果）。
func NoteAppNetState(kind, desc string, attempt int, ok bool, failures int, lastErr string) {
	now := time.Now()
	appNetMu.Lock()
	appNetLast = appNetState{desc: desc, failures: failures, lastErr: lastErr, at: now}
	appNetMu.Unlock()

	switchMu.Lock()
	defer switchMu.Unlock()
	switch kind {
	case "detect":
		if switchActive == nil || now.Sub(switchActive.startedAt) > switchWindow {
			switchActive = &switchRec{startedAt: now}
		}
		switchActive.detectAt = now
		switchActive.detectNet = desc
	case "bind":
		// 只有场次内才记：App 启动那一次 bind 不是换网，不该开一个场次。
		if switchActive == nil {
			return
		}
		switchActive.bindAt = now
		switchActive.bindCount++
		result := "ok"
		if !ok {
			result = "FAIL"
		}
		note := fmt.Sprintf("net=%s attempt=%d %s bindFailures=%d", desc, attempt, result, failures)
		if lastErr != "" {
			note += " err=" + lastErr
		}
		switchActive.bindNote = note
	}
}

// NoteRebind 由 Engine.RebuildSocket 调用：记下「Go 侧换了 fd」这一刻。
// 没有场次时自己开一个 —— 换网后 Dart 阶梯直接调 rebind 是常态，不依赖 detect 先到。
func NoteRebind(gen uint64) {
	now := time.Now()
	switchMu.Lock()
	defer switchMu.Unlock()
	if switchActive == nil || now.Sub(switchActive.startedAt) > switchWindow {
		switchActive = &switchRec{startedAt: now}
	}
	switchActive.rebindAt = now
	switchActive.rebindGen = gen
}

// AppNetLine 供 datapath / rebind / 场次摘要使用的「当前承载网 + 绑定失败」摘要。
// 从未收到推送时返回 net=unknown（这是「不知道」，不是「没绑上」）。
func AppNetLine() string {
	appNetMu.Lock()
	defer appNetMu.Unlock()
	if appNetLast.desc == "" {
		return "net=unknown bindFail=0"
	}
	line := fmt.Sprintf("net=%s bindFail=%d", appNetLast.desc, appNetLast.failures)
	if appNetLast.lastErr != "" {
		line += " lastErr=" + appNetLast.lastErr
	}
	if age := time.Since(appNetLast.at); age > 5*time.Minute {
		line += fmt.Sprintf(" stale=%ds", int(age.Seconds()))
	}
	return line
}

// InSwitchWindow 报告是否处于换网观测窗口（窗口内 datapath 摘要按 1 s 采样）。
// 只影响日志频率，不影响任何判定。
func InSwitchWindow(now time.Time) bool {
	switchMu.Lock()
	defer switchMu.Unlock()
	return switchActive != nil && now.Sub(switchActive.startedAt) < switchWindow
}

// SwitchSummaryTick 由 datapath 的 1 s tick 调用：记首个 dnat 增量、到期写场次摘要。
// 每场换网只写一行（emitted 之后不再重复），异常场景也不刷屏。
func SwitchSummaryTick(now time.Time, snat, dnat uint64) {
	var out string
	switchMu.Lock()
	s := switchActive
	if s == nil {
		switchMu.Unlock()
		return
	}
	if now.Sub(s.startedAt) > switchActiveTTL {
		switchActive = nil
		switchMu.Unlock()
		return
	}
	if !s.baseSet {
		// 场次起点那一刻的 dnat 基线：之后任何增量都算「首个业务回帧」。
		s.dnatBase = dnat
		s.baseSet = true
	}
	if !s.emitted {
		switch {
		case dnat > s.dnatBase:
			s.dnatAt = now
			s.emitted = true
			out = s.summary(snat, dnat, "first-dnat")
		case now.Sub(s.startedAt) >= switchWindow:
			s.emitted = true
			out = s.summary(snat, dnat, "window-closed-no-dnat")
		}
	}
	switchMu.Unlock()
	if out != "" {
		// 只进新管线（zt-events 流）。旧 zt-events.log 不再承载场次摘要：
		// 新格式是唯一来源，旧文件里保留它反而会制造两套时间刻度。
		EmitEvent("ZT-SWITCH", "%s", out)
	}
}

// summary 拼一行换网场次摘要。调用方持有 switchMu。
func (s *switchRec) summary(snat, dnat uint64, tail string) string {
	pos := func(t time.Time) string {
		if t.IsZero() {
			return "-"
		}
		return fmt.Sprintf("+%dms", t.Sub(s.startedAt).Milliseconds())
	}
	detect := s.detectNet
	if detect == "" {
		detect = "-"
	}
	bind := s.bindNote
	if bind == "" {
		bind = "-"
	}
	return fmt.Sprintf(
		"[ZT-SWITCH] %s start=%s detect=%s(%s) bind=%s(count=%d) rebind=%s(gen=%d) firstDnat=%s snat=%d dnat=%d derived=1 | %s",
		tail, s.startedAt.UTC().Format("2006-01-02T15:04:05.000Z"), pos(s.detectAt), detect,
		bind, s.bindCount, pos(s.rebindAt), s.rebindGen, pos(s.dnatAt), snat, dnat, AppNetLine(),
	)
}
