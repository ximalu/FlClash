//go:build cgo

// Engine: Go-side ZeroTier node driver. Owns the node handle, the protected
// physical UDP socket, and the three driver loops:
//
//	receiveLoop   — UDP recv → processWirePacket (wire in)
//	backgroundLoop — deadline-driven processBackgroundTasks (timeouts/retries)
//	engineLoop     — frame queue pull + config snapshot refresh
//
// P0 lifecycle (2026-08-19): strict state machine + single active Engine.
// The C wrapper keeps a GLOBAL singleton ZeroTier Node (flclashtier_zt_node_new
// returns the same pointer while one exists) and a global socket fd — so the
// Go side mirrors that: only one Engine may exist at a time. StartEngine is
// idempotent for RUNNING, waits for STARTING/STOPPING to finish, and never
// creates a second Node/socket.
//
//	STOPPED → STARTING → RUNNING → STOPPING → STOPPED
//
// Stop order (learned from ZerotierFix + libzt comparison):
// close(stopCh) → close UDP socket (receiveLoop unblocks immediately) →
// wg.Wait() (no goroutine inside the C core) → node_delete → clear snapshot.
// The old 500ms-deadline polling is a timeout fallback, NOT the primary stop
// mechanism anymore.
package zerotier

/*
#include "wrapper.h"
#include <stdlib.h>
*/
import "C"

import (
	"errors"
	"fmt"
	"net"
	"net/netip"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"sync/atomic"
	"time"
	"unsafe"
)

const (
	// ZT_VirtualNetworkStatus OK (ZeroTierOne.h).
	statusOK = 1

	snapRefreshInterval = 100 * time.Millisecond
	framePollInterval   = 2 * time.Millisecond
	frameChannelCap     = 256

	// bindRetries is how many times we retry the configured UDP port before
	// giving up. We NEVER fall back to a random port: changing the endpoint
	// silently breaks every peer's learned path (observed on 2026-08-19:
	// i3 saw the phone node as RELAY -1 after 9993 bind failed and the engine
	// grabbed a random port). Retrying gives a closing socket time to
	// actually release.
	bindRetries   = 5
	bindRetryWait = 200 * time.Millisecond
)

// EngineState is the public lifecycle state of an Engine.
type EngineState int

const (
	StateStopped EngineState = iota
	StateStarting
	StateRunning
	StateStopping
)

func (s EngineState) String() string {
	switch s {
	case StateStopped:
		return "STOPPED"
	case StateStarting:
		return "STARTING"
	case StateRunning:
		return "RUNNING"
	case StateStopping:
		return "STOPPING"
	}
	return "UNKNOWN"
}

// Engine implements FrameSender.
var _ FrameSender = (*Engine)(nil)

// Engine owns the ZeroTier node, the physical UDP socket and all driver
// goroutines. Exactly one Engine is active at a time (see globalEngineMu).
type Engine struct {
	cfg     Config
	homeDir string

	mu    sync.Mutex // guards state / node / conn
	state EngineState

	node *C.flclashtier_zt_node

	// udpConn 是物理 UDP socket。用 atomic.Pointer 而非普通字段：RebuildSocket
	// 需要在不停止 receiveLoop 的前提下热替换 socket（2026-11-17 现场：
	// WiFi→蜂窝后旧 NAT 映射过期，ZT 永远打不了洞，只能重启 App）。
	// receiveLoop 每轮 .Load() 取当前值，重建时不会退出 goroutine。
	udpConn atomic.Pointer[net.UDPConn]
	// udpConn6 是可选的 IPv6 物理 socket（见 bind.go listenUDPReuse6）。
	// nil = 本机没有可用 IPv6，或该端口 v6 绑定失败（不致命）。
	udpConn6 atomic.Pointer[net.UDPConn]

	// protectFn 记住 StartEngine 传入的 protect 回调（返回值 = 该 fd 是否真的
	// 被排除在 VPN 之外，并已绑到当前物理网络）。RebuildSocket 必须对新 fd
	// 重新 protect，否则新 socket 会重新被 TUN 捕获；返回 false 时必须
	// fail closed —— 带着一个仍会被自己 TUN 捕获的 socket 继续跑等于让 ZT
	// UDP 进 TUN 形成环路，故障现象比「启动失败」难查得多。
	protectFn func(int) bool

	// socketGen：物理 UDP socket 世代号，与 TUN 的 gen 完全独立
	// （socketGeneration / tunGeneration 分离，2026-11-17 review 结论）。
	socketGen atomic.Uint64

	// rebuilding 防止 watchdog 与手动触发并发重建。
	rebuilding atomic.Bool

	// restarting 防止并发重建「整个 ZT Node」（比换 socket 更重的一档）。
	restarting atomic.Bool

	// transition 是当前这一次生命周期转换（初次启动 / node 重建）的完成信号。
	// 契约：由开启转换的一方在持有 lifecycleMu 时创建，结束时（成功或失败）关闭；
	// 等待者只持有自己读到的那一代，不回头再读 e.transition——否则旧一代的 close
	// 会唤醒新一代的等待者，那就是新的竞态（台账 #80）。
	transition *transition

	// lifecycleMu 串行化 Stop 与 RestartNode：两者都在拆 node / socket，
	// 交错执行会让 node_delete 与 node_new 撞在一起（C wrapper 的 node 是
	// 全局单例，交错 = use-after-free）。
	lifecycleMu sync.Mutex

	// nodeGen：C 侧 ZT_Node 被创建过几次（1 = 首次启动，2+ = 中途重建过）。
	// 与 socketGen 分开看：2026-11-19 实机日志里 socketGen 涨到 20 而
	// nodeGen 一直是 1，正是「只换 socket、从不重建 node」的证据。
	nodeGen atomic.Uint64

	// socketWatch 状态：判定“有出站、零入站”的通道僵死。
	wdMu        sync.Mutex
	wdLastRxAt  time.Time
	wdLastRxPkt uint64
	wdTxAtRx    uint64
	wdLastFix   time.Time
	// 软探测 / 硬重置的实际执行次数（换网自愈的可观测口径，单测也读它）。
	pathReprobes   atomic.Uint64
	pathRehellos   atomic.Uint64
	pathHardResets atomic.Uint64

	// wdFixes 是自愈**尝试**次数（在 RebuildSocket 之前就递增，历史命名），
	// wdFixOK 是 RebuildSocket 返回 nil 的**成功**次数（只代表 socket 换成了，
	// 不代表链路恢复——后者看 wdRecovery*）。
	wdFixes      int
	wdFixOK      int
	wdHealth     string    // 上次采样判定：ok|idle|stalled|rebuilding（唯一判据实现点）
	wdLastSample time.Time // 上次采样时刻，用于识别采样循环被挂起（Doze）

	// 数据面僵死观测（2026-11-19 实机）：换网后物理层仍能收到对端/根服务器的
	// keepalive（wire rx 每 10s 还在涨），但业务帧零进展（帧不进 flow router、
	// TUN 写不出去）。「有出站、零入站」判据永远看不到这种僵死，所以单独记
	// 一条：帧最近什么时候前进过。
	ztFramesRx      atomic.Uint64 // 交付给 flow router 的 ZT 帧数 = datapath 日志的 frames rx
	ztFramesTx      atomic.Uint64 // 送进 overlay 的业务帧数（SendFrame 成功）= 出站需求的真实来源
	wdFrameAt       time.Time     // 数据帧最近一次前进的时刻（Doze 复位时重设）
	wdFrameMark     uint64        // 上次前进时的 ztFramesRx
	wdFrameTxAt     uint64        // 上次前进时的 sendDemand
	wdFrameFixAt    time.Time     // 上次为数据面僵死重建 socket 的时刻
	wdFrameStalls   int           // 判定数据面僵死的次数
	wdFrameRebuilds int           // 为数据面僵死重建 socket 的次数
	wdFrameFrozenMs int64         // 最近一次判定的冻结时长（暴露给上层，不因重建而清零）
	wdNodeRestarts  int           // 为数据面僵死重建整个 ZT Node 的次数
	wdFrameNodeAt   time.Time     // 上次重建 Node 的时刻（升级限速用）

	// 出向路径失效观测（2026-11-26 拓包实证）：手机→i3 死、i3→手机 通。
	// snat 在涨、dnat 零增长，而其它 peer 的 keepalive 让 wire rx / frames rx
	// 都在涨 → 上面两条判据都判健康，卡了 5 分钟。dnat 是唯一诚实的回帧信号。
	egressStats       func() (snat, dnat uint64) // tun 层注入（adapter 计数器）
	wdEgressAt        time.Time                  // dnat 最近一次前进的时刻
	wdEgressSnat      uint64                     // 上次 dnat 前进时的 snat
	wdEgressDnat      uint64                     // 上次 dnat 前进时的 dnat
	wdEgressGen       uint64                     // 观测时的 socketGen（换了就重置基线）
	wdEgressFrozenMs  int64                      // 最近一次判定的 dnat 冻结时长（ms）
	wdEgressResets    int                        // 本次 egress 故障事件内已做的 peer 级复位次数（dnat 恢复才归零，socket 世代变化不清）
	wdEgressResetAt   time.Time                  // 上次 peer 级复位的时刻（限速用）
	wdEgressWarnAt    time.Time                  // 上次输出 stalled 告警的时刻（限速用）
	wdEgressBackwards uint64                     // 累计观察到计数器回退的次数（A 档诊断用，不参与判据）

	// 配置下发观测（2026-11-27：装新包后 3.5 分钟仍「尚未分配到 IP」，st=0 rev=0）。
	// controller 地址 = network id 的高 40 位，可以只对它一个人做路径复位。
	wdConfigAt        time.Time
	wdConfigTxMark    uint64
	wdConfigNudges    int
	wdConfigNudgeAt   time.Time
	wdConfigFrozenMs  int64
	wdConfigWarnAt    time.Time
	wdConfigRestartAt time.Time

	// 重建后的链路恢复确认：重建 ≠ 恢复。记录重建时的 socketGen / 入站计数，
	// 观察窗口内出现新的 UDP 入站才算 confirmed，超时则记 timeout。
	wdRecoveryGen    uint64
	wdRecoveryRxBase uint64
	wdRecoveryUntil  time.Time
	wdRecoveryDone   bool
	// 恢复确认四态（与网络页一致）：
	//   none        没有重建过，谈不上恢复
	//   pending     socket 已重建，正在等证据
	//   recovered   观察窗口内出现新的 UDP 入站 → 物理接收恢复（唯一正面证据）
	//   inconclusive 观察窗口结束仍无入站 → **不等于失败**，只是没机会验证
	// failed 目前**永不**产生：ZT 层没有可用的主动验证手段，出站包也
	// 证明不了对端收到；业务层 TCP 探测失败属于另一个层面，不并入这里。
	wdRecoveryState        string // none|pending|recovered|inconclusive
	wdRecoveryOK           int
	wdRecoveryInconclusive int

	stopCh chan struct{}
	wg     sync.WaitGroup

	snapMu sync.RWMutex
	snap   Snapshot
	gen    uint64

	routes *RouteTable
	// lastRoutes 是**最近一次有效**的 managed routes。teardown / node 重建 /
	// 换网掉线期间 e.routes 会清空（Ready()=false），但「这个目的地属于 ZT
	// 网段」这个事实没变。flow router 用它把 ZT 流量挡在 mihomo 之外。
	lastRoutes *RouteTable

	frames chan Frame

	// engineGen 是这个 Engine 对象的进程内序号（StartEngine 新建时 +1）；
	// 日志里与 flow router 的 tunGen 配对，用来直接看出「引擎被复用还是新建」
	// （台账 #113）。
	engineGen uint64

	// framesClaim 保证 Frames() 只有一个消费者（见 frames_claim.go）。
	framesClaim framesClaim

	// bgDeadline is the shared next-background-task deadline (ms epoch).
	// receiveLoop updates it from processWirePacket's returned deadline;
	// backgroundLoop consumes it and only calls processBackgroundTasks when
	// the deadline has passed. This mirrors the official Android client
	// (ZeroTierOneService.run()) where one deadline variable is shared
	// between the receive and background paths — without this, a task that
	// processWirePacket schedules (path probe / NAT keepalive / retry) is
	// never observed by backgroundLoop until its own next tick, which can
	// be far away, letting peer paths age out while idle.
	bgMu       sync.Mutex
	bgDeadline int64

	// framesDropped counts frames dropped because the Go frames channel was
	// full (the consumer — adapter → TUN write — could not keep up).
	framesDropped atomic.Uint64

	// 分层计数：物理 UDP 收到多少（wireRx*）、其中 core 处理成功/失败多少。
	// 与 framesDropped / adapter 计数器合起来就能定位「包死在哪一层」。
	wireRxPkts       atomic.Uint64
	wireRx6Pkts      atomic.Uint64
	netNodeRestartAt atomic.Int64
	wireRxBytes      atomic.Uint64
	// netconfRev 是 controller 最后一次下发的网络配置版本号。0 = 还从没拿到	// 过网络配置（未授权 / 配置下发失败），这与「已入网但路由为空」不同，	// 是排查「一直在等配置」最直接的一个数（2026-11-26 现场）。
	netconfRev  atomic.Uint64
	coreProcOK  atomic.Uint64
	coreProcErr atomic.Uint64
}

// ---- global singleton (mirrors the C wrapper's global s_node) ----

var (
	globalEngineMu sync.Mutex
	globalEngine   *Engine // non-nil while an Engine exists (any state)
	globalDone     chan struct{}

	// globalLifecycleMu 串行化「创建新 Engine」与 Stop/RestartNode。
	// 锁序固定：globalLifecycleMu → e.lifecycleMu → (e.mu / globalEngineMu)。
	globalLifecycleMu sync.Mutex
)

// currentEngine returns the active Engine under the global lock.
func currentEngine() *Engine {
	globalEngineMu.Lock()
	defer globalEngineMu.Unlock()
	return globalEngine
}

// setGlobalEngine installs e as the active engine and creates a fresh done
// channel. Caller must hold globalEngineMu.
func setGlobalEngine(e *Engine) {
	globalEngine = e
	globalDone = make(chan struct{})
}

// clearGlobalEngine removes e from the active slot and closes its done
// channel so waiters can proceed. Caller must hold globalEngineMu.
func clearGlobalEngine(e *Engine) {
	if globalEngine == e {
		globalEngine = nil
		if globalDone != nil {
			close(globalDone)
			globalDone = nil
		}
	}
}

// waitGlobalEngine waits until no Engine occupies the active slot.
// Safe to call when no engine exists (returns immediately).
func waitGlobalEngine() {
	globalEngineMu.Lock()
	done := globalDone
	eng := globalEngine
	globalEngineMu.Unlock()
	if eng == nil {
		return
	}
	if done != nil {
		<-done
	}
}

// StopActiveEngine 停止当前槽位里的引擎（如果有），返回是否真的停了一个。
//
// 给 TUN 启动路径用：本次配置**不启用**组网时，不能假设上一次会话的引擎已经
// 被 flow router 的 shutdown 停掉——旧 TUN fd 静默失效时那条路径可能永远读不到
// 退出，于是会留下「引擎 RUNNING + 新 TUN 是 pump」的孤儿：界面如实显示运行中，
// 但 ZT 包没有任何转发路径（台账 #85）。Stop 自身幂等，且经 R-1 的锁序保护。
func StopActiveEngine() bool {
	e := currentEngine()
	if e == nil {
		return false
	}
	e.Stop()
	return true
}

// WaitEngineStopped blocks until no Engine occupies the active slot, or the
// timeout elapses. Returns true if the slot is free, false on timeout.
//
// P0-3: FlClash's TUN teardown is asynchronous — handleStopTun closes the
// sing_tun listener, which makes the flowRouter's mihomoLoop exit and then
// calls eng.Stop() from that goroutine. A new StartEngine racing ahead of
// that teardown would see the old engine still RUNNING and idempotently
// return it, then the old shutdown would Stop the engine under the new
// flowRouter. Call this before StartEngine after a stop to serialize.
func WaitEngineStopped(timeout time.Duration) bool {
	deadline := time.Now().Add(timeout)
	for {
		globalEngineMu.Lock()
		eng := globalEngine
		done := globalDone
		globalEngineMu.Unlock()
		if eng == nil {
			return true
		}
		if done == nil {
			return false
		}
		select {
		case <-done:
			continue
		case <-time.After(time.Until(deadline)):
			return false
		}
	}
}

const (
	// lifecycleWaitTimeout 是「单次等待」的上限，不是整个 StartEngine 调用的总超时。
	lifecycleWaitTimeout = 5 * time.Second
	// lifecycleTotalBudget 是整次 StartEngine 等待的总预算。轮数 × 单次上限只是
	// 理论上界（16 × 5 s ≈ 80 s），不能当成调用方（TUN 启动）能承受的时间；
	// 预算耗尽就明确失败，让调用方按自己的策略重试。
	lifecycleTotalBudget = 15 * time.Second
	// startEngineMaxRounds 限制「等待后重新判定」的轮数：病态时序下不无限重试，
	// 也不新建第二个引擎。
	startEngineMaxRounds = 16
)

var (
	errLifecycleTimeout = errors.New("zt lifecycle: transition did not finish within 5s")
	errLifecycleBusy    = errors.New("zt lifecycle: engine state kept changing; caller must retry")
)

// transition 表示一次生命周期转换（初次启动或 node 重建）的完成信号。
type transition struct {
	done chan struct{}
	once sync.Once
}

func (t *transition) close() {
	if t != nil {
		t.once.Do(func() { close(t.done) })
	}
}

func (e *Engine) beginTransition() *transition {
	e.mu.Lock()
	defer e.mu.Unlock()
	t := &transition{done: make(chan struct{})}
	e.transition = t
	return t
}

func (e *Engine) endTransition(t *transition) { t.close() }

func (e *Engine) currentTransition() *transition {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.transition
}

// StartEngine creates the node, binds+protects the UDP socket, starts the
// driver loops and joins the configured network.
//
// 生命周期契约（R-1 修复，2026-12-03，见台账 #80）：
//   - 任意时刻最多一个 Engine 持有进程级 C 资源；对象存在即视为有效 owner，
//     **不再把 STOPPED 当成「陈旧槽位」而另建新引擎**。
//   - RUNNING → 幂等返回；STARTING/STOPPING/重建中 → 有界等待后**重新判定**，
//     绝不直接返回等待前的对象。
//   - 单次等待 ≤ lifecycleWaitTimeout(5 s)，整次调用另有 lifecycleTotalBudget
//     (15 s) 总预算；任一用尽都返回明确错误——不新建引擎，也不返回可能已失去
//     owner 身份的对象（16 轮 × 5 s 只是理论上界，不是给调用方的时间预算）。
//   - 只有槽位为空才创建，创建段持 lifecycleMu（与 Stop/RestartNode 串行），
//     锁顺序固定 lifecycleMu → globalEngineMu。
func StartEngine(cfg Config, protect func(int) bool, homeDir string) (*Engine, error) {
	deadline := time.Now().Add(lifecycleTotalBudget)
	for round := 0; round < startEngineMaxRounds; round++ {
		if time.Now().After(deadline) {
			break // 总预算耗尽：走下面的最后验证，不新建引擎
		}
		globalEngineMu.Lock()
		eng := globalEngine
		slotDone := globalDone
		var state EngineState
		var trans *transition
		if eng != nil {
			state = eng.getState()
			trans = eng.currentTransition()
		}
		globalEngineMu.Unlock()

		if eng == nil {
			globalLifecycleMu.Lock()
			globalEngineMu.Lock()
			if globalEngine != nil {
				// 抢锁期间别人建好了：回到循环顶部重新验证。
				globalEngineMu.Unlock()
				globalLifecycleMu.Unlock()
				continue
			}
			e := &Engine{
				cfg:        cfg,
				homeDir:    homeDir,
				state:      StateStarting,
				stopCh:     make(chan struct{}),
				routes:     NewRouteTable(),
				lastRoutes: NewRouteTable(),
				frames:     make(chan Frame, frameChannelCap),
				engineGen:  nextEngineGen(),
			}
			// 先装转换信号再公布槽位：否则并发的 StartEngine 会读到
			// state=STARTING 而 transition=nil，退到 slotDone 上等一个「启动成功
			// 也不关闭」的通道（只能 5 s 超时，调用方退回 pump，丢掉 ZT 出口）。
			ch := e.beginTransition()
			setGlobalEngine(e)
			globalEngineMu.Unlock()
			err := e.start(cfg, protect, homeDir)
			if err != nil {
				recordStartError(err)
				// 先落到终态（node 已删、槽位已清）再唤醒等待者：反过来的话
				// 等待者会在一代已关闭的转换上反复重新判定，白烧轮数。
				e.abort(err)
				e.endTransition(ch)
				globalLifecycleMu.Unlock()
				return nil, err
			}
			clearStartError()
			e.setState(StateRunning)
			e.endTransition(ch)
			globalLifecycleMu.Unlock()
			Infof("[ZT] engine RUNNING (node=%010x port=%d engineGen=%d)", e.nodeAddress(), e.boundPort(), e.EngineGen())
			return e, nil
		}

		switch state {
		case StateRunning:
			// 唯一有效 owner：幂等返回（只刷新 protect 回调）。
			eng.setProtectFn(protect)
			Infof("[ZT] engine reused (state=RUNNING) engineGen=%d node=%010x", eng.EngineGen(), eng.nodeAddress())
			return eng, nil
		case StateStarting:
			if trans == nil {
				// 防御性分支（转换信号已先于槽位公布，正常不可达）：
				// slotDone 在启动成功时不会关闭，等它只会白等一个超时。
				time.Sleep(time.Millisecond)
				continue
			}
			if err := waitLifecycle(trans.done, deadline); err != nil {
				return nil, err
			}
		case StateStopping:
			if eng.restarting.Load() {
				if err := waitLifecycle(transitionDone(trans, slotDone), deadline); err != nil {
					return nil, err
				}
			} else if err := waitLifecycle(slotDone, deadline); err != nil {
				return nil, err
			}
		case StateStopped:
			if eng.restarting.Load() {
				if trans == nil {
					return nil, errLifecycleBusy
				}
				if err := waitLifecycle(trans.done, deadline); err != nil {
					return nil, err
				}
			} else if err := waitLifecycle(slotDone, deadline); err != nil {
				// teardown 已完成但槽位未清（Stop 收尾阶段）：等这一代释放。
				return nil, err
			}
		default:
			return nil, errLifecycleBusy
		}
		// 等待结束只代表「某个生命周期事件结束了」，对象身份必须回到顶部重新验证。
	}
	// 轮数/总预算耗尽：最后再验证一次 owner。若此刻已是干净的 RUNNING，返回它；
	// 否则明确失败让调用方重试——**绝不在这里新建第二个引擎**。
	globalEngineMu.Lock()
	eng := globalEngine
	globalEngineMu.Unlock()
	if eng != nil && eng.getState() == StateRunning {
		eng.setProtectFn(protect)
		return eng, nil
	}
	return nil, errLifecycleBusy
}

// transitionDone 选这一次等待该盯哪一代通道：转换中盯转换，拆除中盯槽位释放。
func transitionDone(t *transition, slotDone chan struct{}) chan struct{} {
	if t != nil {
		return t.done
	}
	return slotDone
}

// waitLifecycle 等待 ch 关闭，同时受两个上界约束：单次 ≤ lifecycleWaitTimeout、
// 整次调用 ≤ deadline（lifecycleTotalBudget）。任一上界用尽都返回错误。
func waitLifecycle(ch chan struct{}, deadline time.Time) error {
	d := time.Until(deadline)
	if d <= 0 {
		return errLifecycleBusy
	}
	if d > lifecycleWaitTimeout {
		d = lifecycleWaitTimeout
	}
	return waitBounded(ch, d)
}

// waitBounded 有界等待；ch 为 nil 视为无法等待（调用方应立刻返回错误）。
func waitBounded(ch chan struct{}, d time.Duration) error {
	if ch == nil {
		return errLifecycleBusy
	}
	timer := time.NewTimer(d)
	defer timer.Stop()
	select {
	case <-ch:
		return nil
	case <-timer.C:
		return errLifecycleTimeout
	}
}

// start performs the actual bring-up. On any error the caller must call
// abort() to release the global slot.
func (e *Engine) start(cfg Config, protect func(int) bool, homeDir string) error {
	diagSetHome(homeDir)
	ztEventSetHome(homeDir)
	// 日志管线：幂等。node restart 会再次走到这里，但那不是新的运行实例。
	ztLogOpen()
	// 2026-11-30（0.9.37）：会话起点标记。导出日志里必须能一眼定位「本次运行
	// 从哪一刻开始」，切窗不再靠猜零点（此前四天历史混在同一份导出里，`--since`
	// 只能靠人肉对首场时间）。前缀 `[boot] session start` 逐字节冻结：0.9.38 只
	// 允许在这之后追加静态字段，不许改前缀与字段顺序。
	Infof("[boot] session start")
	identityPath := filepath.Join(homeDir, IdentityFileName)
	if homeDir != "" {
		cpath := C.CString(identityPath)
		C.flclashtier_zt_set_identity_path(cpath)
		C.free(unsafe.Pointer(cpath))
	}
	// 「换节点地址」= Central 里要重新授权，必须能从日志一眼分出是读到了
	// 已有 identity，还是这次新建了一个（0.9.19 前的日志只有 node created，
	// 两种情况长得一模一样，2026-11-26 排查「一直在等配置」时就卡在这里）。
	hadIdentity := false
	if homeDir != "" {
		if st, err := os.Stat(identityPath); err == nil && st.Size() > 0 {
			hadIdentity = true
		}
	}

	node := C.flclashtier_zt_node_new()
	if node == nil {
		return errors.New("ZT_Node_new failed")
	}
	e.mu.Lock()
	e.node = node
	e.mu.Unlock()
	nodeGen := e.nodeGen.Add(1)
	addr := uint64(C.flclashtier_zt_node_address())
	if hadIdentity {
		Infof("[ZT] identity loaded: address=%010x nodeGen=%d", addr, nodeGen)
	} else {
		Warnf("[ZT] NO identity file (%s) — generated a NEW node %010x; authorize it in ZeroTier Central", identityPath, addr)
	}
	// 补丁自检：硬 reset 与软探测都必须真的在静态库里。缺了只会表现为「稳定地
	// 243 s 才恢复」，是最难反推的一种失败（见 issues-backlog #13/G3）。
	patchLevel := int(C.flclashtier_zt_patch_level())
	Infof("[ZT] core %s patchLevel=%d (1=reset paths, 2=+soft reprobe)",
		C.GoString(C.flclashtier_zt_version()), patchLevel)
	if patchLevel < 3 {
		Warnf("[ZT] static library is missing the relayed-HELLO patch (level 3): a network switch will not tell peers our new endpoint, so recovery falls back to the 60 s HELLO period")
	}

	// Physical UDP socket: bind the configured/default port. NEVER a random
	// fallback — endpoint stability is a hard invariant (P0-1).
	port := cfg.Port
	if port == 0 {
		port = DefaultPort
	}
	conn, err := bindPort(port)
	if err != nil {
		return fmt.Errorf("bind UDP port %d: %w", port, err)
	}
	e.udpConn.Store(conn)
	e.mu.Lock()
	e.protectFn = protect
	e.mu.Unlock()

	// Get the raw fd WITHOUT detaching the socket from Go's runtime poller.
	// ⚠️ P0-3 deadlock root cause (2026-08-19): the previous code used
	// conn.File(), which dup()s the fd AND detaches the original from the
	// poller — after that, ReadFromUDP ignores SetReadDeadline and blocks
	// forever in a raw syscall. Meanwhile the C wrapper held the dup fd, so
	// conn.Close() could not actually close the socket, so FD.Close() waited
	// on the stuck read's readLock → Stop() deadlocked (seen in TestD 100x
	// stress). SyscallConn() hands out the original fd without dup and
	// without poller detachment: SetReadDeadline keeps working and Close()
	// unblocks a pending read (verified experimentally).
	fd, err := socketFd(conn)
	if err != nil {
		return fmt.Errorf("udpConn.SyscallConn: %w", err)
	}

	// Android: protect() 只保证 socket 绕开我们自己的 TUN；Kotlin 侧在同一次
	// 回调里还会把 fd 绑到当前物理网络（Network.bindSocket），这才是新 socket
	// 能跟着 WiFi↔蜂窝切换走的关键。返回 false = 这个 fd 仍会被自己的 TUN
	// 捕获 → fail closed，宁可启动失败也不要一条静默坏掉的数据面。
	// Linux 测试主机 protect == nil，整段跳过。
	if protect != nil && !protect(fd) {
		_ = conn.Close()
		return fmt.Errorf("protect(fd=%d) failed: socket would loop back into our own TUN", fd)
	}
	C.flclashtier_zt_set_socket_fd(C.int(fd))
	gen := e.socketGen.Add(1)
	Infof("[ZT-SOCKET] bind gen=%d addr=%s fd=%d", gen, conn.LocalAddr().String(), fd)
	e.attachSocket6(port, protect)
	e.DiagSnapshot("socket-bind")

	nwid, err := ParseNWID(cfg.NetworkID)
	if err != nil {
		return err
	}

	e.wg.Add(6)
	go e.receiveLoop()
	go e.receiveLoop6()
	go e.backgroundLoop()
	go e.engineLoop()
	go e.socketWatchdog()
	go e.obsLoop()

	rc := C.flclashtier_zt_join(C.uint64_t(nwid))
	if rc != 0 {
		return fmt.Errorf("join 0x%016x rc=%d", nwid, int(rc))
	}
	Infof("[ZT] join 0x%016x rc=%d", nwid, int(rc))
	// 若 Kotlin 在引擎就绪前已经报过当前网络的地址，这里补发一次（v6 走直连的关键）。
	applyPendingLocalAddrs()
	e.DiagSnapshot("engine-start")
	return nil
}

// socketFd returns the underlying fd of a UDPConn without dup and without
// detaching it from the runtime poller (see start() for why this matters).
func socketFd(conn *net.UDPConn) (int, error) {
	rc, err := conn.SyscallConn()
	if err != nil {
		return -1, err
	}
	fd := -1
	var ctlErr error
	if err := rc.Control(func(f uintptr) {
		fd = int(f)
	}); err != nil {
		return -1, err
	}
	if ctlErr != nil {
		return -1, ctlErr
	}
	if fd < 0 {
		return -1, errors.New("SyscallConn.Control returned no fd")
	}
	return fd, nil
}

// abort cleans up a failed start and releases the global slot. Idempotent.
// Must mirror Stop's ordering: stop accepting work → close socket (unblocks
// receiveLoop) → wg.Wait() → node_delete — because goroutines may already be
// running when a late start step (e.g. join) fails.
func (e *Engine) abort(startErr error) {
	Warnf("[ZT] engine start failed: %v", startErr)
	select {
	case <-e.stopCh:
		// already closed
	default:
		close(e.stopCh)
	}
	if c := e.udpConn.Swap(nil); c != nil {
		c.Close()
	}
	e.wg.Wait()
	e.mu.Lock()
	if e.node != nil {
		C.flclashtier_zt_node_delete(e.node)
		e.node = nil
	}
	e.state = StateStopped
	e.mu.Unlock()
	C.flclashtier_zt_set_socket_fd(C.int(-1))

	globalEngineMu.Lock()
	clearGlobalEngine(e)
	globalEngineMu.Unlock()
}

// Stop tears the engine down and releases the global slot. Idempotent.
//
// Stop = teardown()（拆除 node/socket/goroutine，Engine 对象保留）+ 释放全局
// 槽位。拆除顺序单独拆成 teardown 是为了让 RestartNode 复用同一条安全路径：
// 「关 VPN」和「换网僵死后重建 node」必须用同一套顺序，否则两条路径迟早
// 各自演化出不同的竞态。
func (e *Engine) Stop() {
	globalLifecycleMu.Lock()
	defer globalLifecycleMu.Unlock()
	e.lifecycleMu.Lock()
	defer e.lifecycleMu.Unlock()

	wasRunning := e.getState() != StateStopped
	e.teardown()

	globalEngineMu.Lock()
	clearGlobalEngine(e)
	globalEngineMu.Unlock()
	if wasRunning {
		// 关闭 VPN = 一次完整的运行周期结束，启动错误随之失效。
		clearStartError()
		Infof("[ZT] engine STOPPED engineGen=%d", e.engineGen)
		// 0.9.37：会话终点标记，与 `[boot] session start` 成对（前缀同样冻结）。
		Infof("[boot] session end")
	}
	// 管线收尾：停止接收、按优先级排空、未结束的 incident 记 UNCONFIRMED_END。
	ztLogClose("vpn-stop")
}

// teardown 按加固顺序拆除驱动循环、物理 socket 与 C node，但**保留 Engine
// 对象本身**（frames channel / routes / cfg / protectFn 都留着），这样重建
// 之后 flow router 与 adapter 持有的 *Engine 依旧有效。
//
//  1. close(stopCh)            — stop accepting new work
//  2. close UDP socket          — receiveLoop unblocks immediately
//  3. wg.Wait()                 — no goroutine inside the C core anymore
//  4. node_delete               — safe to release the C node
//  5. clear snapshot / routes / bg deadline
//  6. 换一条新的 stopCh          — 留给下一次 start 用的干净通道
//
// 调用方必须持有 lifecycleMu。
func (e *Engine) teardown() {
	e.mu.Lock()
	if e.state == StateStopped {
		e.mu.Unlock()
		return
	}
	e.state = StateStopping
	stopCh := e.stopCh
	e.mu.Unlock()

	Infof("[ZT-TEARDOWN] 1/6 stopCh closed (state=STOPPING)")
	close(stopCh)

	// Closing the socket makes receiveLoop's ReadFromUDP return immediately
	// (use of closed network connection) — it no longer waits up to 500ms.
	if c := e.udpConn.Swap(nil); c != nil {
		_ = c.Close()
	}
	if c := e.udpConn6.Swap(nil); c != nil {
		_ = c.Close()
	}
	C.flclashtier_zt_set_socket_fd6(C.int(-1))
	Infof("[ZT-TEARDOWN] 2/6 UDP socket closed")

	// 带超时的等待：正常应在毫秒级退出。超时 = 某个 goroutine 卡在 C core
	// 里，或（2026-11-24 实机）在 wg 内的 goroutine 里同步调 RestartNode →
	// teardown 等自己。这时不能无限等，必须把 goroutine 栈落盘，否则下次
	// 还是只有一行 "restarting ZeroTier node" 看不出死在哪。
	waitDone := make(chan struct{})
	go func() {
		e.wg.Wait()
		close(waitDone)
	}()
	select {
	case <-waitDone:
		Infof("[ZT-TEARDOWN] 4/7 goroutines exited")
	case <-time.After(3 * time.Second):
		Warnf("[ZT-TEARDOWN] goroutines still inside the core after 3s — dumping stacks (self-deadlock?)")
		// 只 dump 栈：此时可能有 goroutine 正持有 C 侧 node mutex，
		// 再去取 peer 快照会把诊断自己也卡死。
		diagDumpGoroutines("teardown-stuck")
		<-waitDone
		Infof("[ZT-TEARDOWN] 4/7 goroutines exited (late)")
	}
	if e.node != nil {
		Infof("[ZT-TEARDOWN] 5/7 releasing ZeroTier node")
	}

	e.mu.Lock()
	if e.node != nil {
		C.flclashtier_zt_node_delete(e.node)
		e.node = nil
	}
	e.state = StateStopped
	e.stopCh = make(chan struct{})
	e.mu.Unlock()
	C.flclashtier_zt_set_socket_fd(C.int(-1))

	e.routes.Clear()
	e.snapMu.Lock()
	e.snap = Snapshot{}
	e.gen = 0
	e.snapMu.Unlock()

	e.bgMu.Lock()
	e.bgDeadline = 0
	e.bgMu.Unlock()
	Infof("[ZT-TEARDOWN] 6/6 done")
	e.DiagSnapshot("teardown-done")
}

// RestartNode 重建整个 ZeroTier Node：走同一套 teardown，然后用**同一个
// Engine 对象**重新 node_new + bind + protect + join。
//
// 为什么需要它（2026-11-19 真机回归）：RebuildSocket 只换物理 fd，换完之后
// frames 依旧是 0（gen=2 空转 39s / 80s），真正见效的动作只有「杀进程重启」。
// 整包重启（SetupAction.setRunning）代价太大，而且走的还是「重启 mihomo +
// flow router」那条路 —— 日志里连一条 `[ZT] node created` 都没有。这里在 Go
// 内部重建 node，Engine 指针、frames channel、flow router 全部不用动。
//
// 与 Stop 的区别：不释放全局槽位（同一个 Engine 继续占用），所以并发进来的
// StartEngine 仍然幂等拿到它，不会出现「新 flow router 挂在已停止引擎上」。
func (e *Engine) RestartNode(reason string) (err error) {
	// 事实记录：在返回时写，包含失败。reason 以 watchdog: 开头 = 引擎自己动的。
	prevGen := e.nodeGen.Load()
	defer func() { ztLogNodeRestart(reason, prevGen, e.nodeGen.Load(), err) }()

	if !e.restarting.CompareAndSwap(false, true) {
		return errors.New("node restart already in progress")
	}
	defer e.restarting.Store(false)

	globalLifecycleMu.Lock()
	defer globalLifecycleMu.Unlock()
	e.lifecycleMu.Lock()
	defer e.lifecycleMu.Unlock()

	if e.getState() == StateStopped {
		return errors.New("engine stopped")
	}

	tr := e.beginTransition()
	defer e.endTransition(tr)
	cfg, protect, homeDir := e.cfg, e.protectFn, e.homeDir

	Warnf("[ZT] restarting ZeroTier node (reason %q): socket rebuild alone did not restore frames", reason)
	coldStart.begin(reason)
	e.DiagSnapshot("node-restart-begin")

	e.teardown()
	coldStart.markTeardown()
	if err := e.start(cfg, protect, homeDir); err != nil {
		recordStartError(err)
		e.abort(err) // 重建失败：释放全局槽位，下一次 TUN 启动会建全新 Engine
		e.DiagSnapshot("node-restart-failed")
		return err
	}
	e.setState(StateRunning)
	// 任何来源的 node 重启（上层阶梯 / 帧看门狗）都必须把看门狗基线一起归零：
	// 2026-11-27 日志里阶梯已在 00:27:19 重启过 node，帧看门狗仍拿重启前的历史
	// 在 00:27:34 又重启一次（15 s 内两次 teardown，纯浪费）。
	e.resetWatchdogBaselines(time.Now())
	coldStart.markNodeUp(e.socketGen.Load(), e.nodeGen.Load())
	Infof("[ZT] node restarted (reason %q): node=%010x port=%d nodeGen=%d socketGen=%d",
		reason, e.nodeAddress(), e.boundPort(), e.nodeGen.Load(), e.socketGen.Load())
	e.DiagSnapshot("node-restart-ok")
	return nil
}

// setProtectFn 更新物理 socket 的 protect 回调（VpnService 实例换了就要换）。
// networkNodeRestartMinGap 给「换网触发的 node 重建」限速。
// 0.9.28 试验期间曾降到 20 s（为了快速冷启动对照），0.9.29 回到 45 s：
// 冷启动路线已被实测否定（蜂窝上真冷启动也要 3 分钟以上），恢复原来的保守值。
const networkNodeRestartMinGap = 45 * time.Second

// markNetworkNodeRestart 给「换网触发的 node 重建」限速：45 秒一次。
func (e *Engine) markNetworkNodeRestart() bool {
	now := time.Now()
	if !e.netNodeRestartAt.CompareAndSwap(0, now.UnixMilli()) {
		prev := e.netNodeRestartAt.Load()
		if now.UnixMilli()-prev < networkNodeRestartMinGap.Milliseconds() {
			return false
		}
		e.netNodeRestartAt.Store(now.UnixMilli())
	}
	return true
}

func (e *Engine) setProtectFn(protect func(int) bool) {
	if protect == nil {
		return
	}
	e.mu.Lock()
	e.protectFn = protect
	e.mu.Unlock()
}

func (e *Engine) getState() EngineState {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.state
}

func (e *Engine) setState(s EngineState) {
	e.mu.Lock()
	e.state = s
	e.mu.Unlock()
}

// nodeAddress returns the ZT node address (0 if node is gone).
func (e *Engine) nodeAddress() uint64 {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.node == nil {
		return 0
	}
	return uint64(C.flclashtier_zt_node_address())
}

// boundPort returns the local UDP port the engine is bound to (0 if none).
func (e *Engine) boundPort() int {
	e.mu.Lock()
	defer e.mu.Unlock()
	conn := e.udpConn.Load()
	if conn == nil {
		return 0
	}
	if la, ok := conn.LocalAddr().(*net.UDPAddr); ok {
		return la.Port
	}
	return 0
}

// ---- FrameSender implementation ----

// Current returns the latest config snapshot.
func (e *Engine) Current() (Snapshot, bool) {
	e.snapMu.RLock()
	defer e.snapMu.RUnlock()
	if e.snap.Nwid == 0 || e.snap.Mac == 0 {
		return Snapshot{}, false
	}
	return e.snap, true
}

// MatchRoute returns the managed route covering addr.
func (e *Engine) MatchRoute(addr netip.Addr) *Route { return e.routes.Match(addr) }

// MatchLastKnownRoute 判断 addr 是否落在**最近一次有效**的 ZT managed routes 里。
// 换网 / node 重建期间的 e.routes 是空的，但命中这里的包仍然属于 ZT 网段：
// 必须丢弃（等 ZT 恢复后由上层 TCP 重传），绝不能交给 mihomo——真机实测
// 2026-11-25 22:10:44 起 mihomo 把 192.168.196.81:4533 当 192.168.0.0/16
// Direct 直连，3.5 分钟全是 i/o timeout。
func (e *Engine) MatchLastKnownRoute(addr netip.Addr) *Route {
	if e == nil || e.lastRoutes == nil {
		return nil
	}
	return e.lastRoutes.Match(addr)
}

// logPeerPaths 打一行 peer/path 摘要（诊断用）：address role lat paths pref lastRx。
func (e *Engine) logPeerPaths(stage string) {
	snap := e.PeerSnapshot()
	if !snap.Known {
		Infof("[ZT-PEERS] %s: no live node", stage)
		return
	}
	now := time.Now().UnixMilli()
	parts := make([]string, 0, len(snap.Peers))
	for _, p := range snap.Peers {
		lastRx := int64(-1)
		if p.LastReceiveAtMs > 0 {
			lastRx = (now - p.LastReceiveAtMs) / 1000
		}
		parts = append(parts, fmt.Sprintf("%s[R%s lat=%d paths=%d pref=%d lastRx=%ds]",
			p.Address, p.Role, p.LatencyMs, p.PathCount, p.PreferredPaths, lastRx))
	}
	Infof("[ZT-PEERS] %s (%d peers): %s", stage, len(snap.Peers), strings.Join(parts, " "))
}

// PeerRxDigest 给出一行「对端还在不在跟我们说话」的证据（T2 观测补丁，2026-11-28）。
//
// 为什么需要它：H2（CGNAT 映射已死，对端根本收不到我们的包）与 H3（两边都在等
// 对方先发包）在手机侧看起来一样 —— 都是 dnat 冻结、wire rx 也归零。区别在于
// **对端有没有在发**：LastReceiveAtMs 前进说明入向包还在进来（更像 H3：我们收到了
// 却回不去 / 不去回），一直不前进说明连入向包都没有（更像 H2 的单向死亡）。
// 这个信号现成（PeerSnapshot），不需要抓包，所以塞进 datapath 摘要和 soft reprobe
// 行里，一场换网就能看方向。
//
// 只读：一次 C 侧快照，不触发任何探测、重试或路径变更。
func (e *Engine) PeerRxDigest() string {
	return e.PeerDigestNow().Text()
}

// PeerDigestNow 拉一次对端快照并转成 D2 摘要（只读，一次 C 快照）。
//
// 与 PeerRxDigest 同源：都走 BuildPeerDigest，保证 datapath 行尾的 peerRx 段
// 与 10 s 一行的 D2 记录永远说同一件事，不会出现两套口径。
func (e *Engine) PeerDigestNow() PeerDigest {
	if e == nil {
		return PeerDigest{}
	}
	return BuildPeerDigest(e.PeerSnapshot(), time.Now().UnixMilli())
}

// Ready reports whether at least one usable ZT managed route exists.
func (e *Engine) Ready() bool { return e.routes.Count() > 0 }

// Frames delivers Ethernet frames received from the ZT network.
func (e *Engine) Frames() <-chan Frame { return e.frames }

// FramesDropped reports how many inbound frames were dropped because the
// frames channel was full (consumer backpressure).
func (e *Engine) FramesDropped() uint64 { return e.framesDropped.Load() }

// FrameQueueCapacity reports the C-side received-frame ring queue capacity.
func FrameQueueCapacity() int { return int(C.flclashtier_zt_frame_queue_capacity()) }

// DataPathCounters exposes the C-side ring-queue drop count and the physical
// wire send statistics (successes plus errno classes). These are the numbers
// that separate "packets lost inside our pipeline" from "packets lost on the
// physical ZeroTier path".
func (e *Engine) DataPathCounters() (frameDropped, sendOK, sendEAGAIN, sendENOBUFS, sendOther uint64) {
	var ok, ea, en, ot C.uint64_t
	C.flclashtier_zt_wire_send_stats(&ok, &ea, &en, &ot)
	return uint64(C.flclashtier_zt_frame_dropped()), uint64(ok), uint64(ea), uint64(en), uint64(ot)
}

// ConfigRevision 返回 controller 最后一次下发的 netconf 版本号。
// 0 = 从未拿到网络配置（未授权 / 下发失败），不是「入网了但没路由」。
func (e *Engine) ConfigRevision() uint64 { return e.netconfRev.Load() }

// WireByteTotals 返回 ZT wire 层的累计收发字节：rx 在 Go 收包处计数，
// tx 在 C wrapper 的 sendto 成功分支计数。UI 用两次采样的差值算速率，
// 所以这里只给累计值，不在 Go 侧再造一套滑动窗口。
func (e *Engine) WireByteTotals() (rxBytes, txBytes uint64) {
	var tx C.uint64_t
	C.flclashtier_zt_wire_tx_bytes(&tx)
	return e.wireRxBytes.Load(), uint64(tx)
}

// WireRecvCounters 返回物理侧收包与 core 处理的计数：
// rxPkts/rxBytes 是 UDP socket 真实收到的，procOK/procErr 是交给 core 后
// processWirePacket 的结果。三层（wire rx → core process → frame rx）
// 对不上就能判断包死在哪一层。
func (e *Engine) WireRecvCounters() (rxPkts, rxBytes, procOK, procErr uint64) {
	return e.wireRxPkts.Load(), e.wireRxBytes.Load(), e.coreProcOK.Load(), e.coreProcErr.Load()
}

// SendFrame sends one Ethernet frame into the ZT network.
func (e *Engine) SendFrame(f Frame) error {
	e.mu.Lock()
	node := e.node
	e.mu.Unlock()
	if node == nil {
		return ErrNoNode
	}
	if len(f.Data) == 0 {
		return ErrEmptyFrame
	}
	var deadline int64
	rc := C.flclashtier_zt_send_frame(
		C.uint64_t(f.Nwid), C.uint64_t(f.SrcMAC), C.uint64_t(f.DstMAC),
		C.uint16_t(f.EtherType), C.uint16_t(f.VlanID),
		unsafe.Pointer(&f.Data[0]), C.uint(len(f.Data)),
		(*C.int64_t)(unsafe.Pointer(&deadline)),
	)
	if rc != 0 {
		return fmt.Errorf("ZT_Node_processVirtualNetworkFrame rc=%d", int(rc))
	}
	// processVirtualNetworkFrame also returns a next-background-task deadline
	// (path probing / retransmission scheduling). Dropping it deferred work the
	// core had already asked for, so outbound traffic could stall while
	// backgroundLoop kept sleeping on a far-away deadline.
	e.ztFramesTx.Add(1)
	e.publishDeadline(deadline)
	return nil
}

// publishDeadline records an earlier background-task deadline requested by a
// ZT_Node_* call. Every ZT entry point (processWirePacket,
// processVirtualNetworkFrame, processBackgroundTasks) returns one; the earliest
// wins so backgroundLoop never sleeps past work the core scheduled.
func (e *Engine) publishDeadline(d int64) {
	if d <= 0 {
		return
	}
	e.bgMu.Lock()
	if e.bgDeadline == 0 || d < e.bgDeadline {
		e.bgDeadline = d
	}
	e.bgMu.Unlock()
}

// SubscribeMulticast joins a multicast group on a network. adi is the
// ZeroTier multicast ADI (IPv4 ARP groups use the target IP as big-endian
// uint32; 0 otherwise).
func (e *Engine) SubscribeMulticast(nwid, mac uint64, adi uint32) error {
	e.mu.Lock()
	node := e.node
	e.mu.Unlock()
	if node == nil {
		return ErrNoNode
	}
	rc := C.flclashtier_zt_multicast_subscribe(C.uint64_t(nwid), C.uint64_t(mac), C.uint32_t(adi))
	if rc != 0 {
		return fmt.Errorf("multicastSubscribe rc=%d", int(rc))
	}
	return nil
}

// ---- driver loops ----

// receiveLoop feeds every received UDP datagram into the ZT core.
// Primary exit: socket close (ReadFromUDP returns use-of-closed-network).
// The 500ms read deadline is a fallback so a wedged read still lets the
// loop observe stopCh — it is NOT the stop mechanism anymore.
// attachSocket6 尝试为物理路径加一条 IPv6 socket。失败只记日志、不阻断启动：
// WiFi 只有 IPv4 时它本来就是可有可无的，蜂窝/公网才是它的价值所在。
func (e *Engine) attachSocket6(port int, protect func(int) bool) {
	conn, err := listenUDPReuse6(port)
	if err != nil {
		Infof("[ZT-SOCKET] ipv6 socket unavailable on port %d: %v", port, err)
		return
	}
	fd, err := socketFd(conn)
	if err != nil {
		_ = conn.Close()
		Warnf("[ZT-SOCKET] ipv6 SyscallConn: %v", err)
		return
	}
	if protect != nil && !protect(fd) {
		_ = conn.Close()
		Warnf("[ZT-SOCKET] protect(fd=%d) failed on ipv6 socket: keeping IPv4 only", fd)
		return
	}
	e.udpConn6.Store(conn)
	C.flclashtier_zt_set_socket_fd6(C.int(fd))
	Infof("[ZT-SOCKET] ipv6 socket bound addr=%s fd=%d", conn.LocalAddr().String(), fd)
}

func (e *Engine) receiveLoop() {
	e.receiveLoopOn(&e.udpConn, false)
}

func (e *Engine) receiveLoop6() {
	e.receiveLoopOn(&e.udpConn6, true)
}

func (e *Engine) receiveLoopOn(holder *atomic.Pointer[net.UDPConn], v6 bool) {
	defer e.wg.Done()
	buf := make([]byte, 16384)
	for {
		select {
		case <-e.stopCh:
			return
		default:
		}
		conn := holder.Load()
		if conn == nil {
			// RebuildSocket 正在热替换 socket：等它装好再继续，不要退出。
			select {
			case <-e.stopCh:
				return
			case <-time.After(20 * time.Millisecond):
			}
			continue
		}
		_ = conn.SetReadDeadline(time.Now().Add(500 * time.Millisecond))
		n, from, err := conn.ReadFromUDP(buf)
		if err != nil {
			if isClosedErr(err) {
				// Stop() 关 socket → 退出；RebuildSocket 关 socket → 换上
				// 新 conn 继续跑（不退出 goroutine）。
				select {
				case <-e.stopCh:
					return
				default:
				}
				if e.rebuilding.Load() {
					continue
				}
				return
			}
			if isTimeoutErr(err) {
				continue
			}
			Warnf("[ZT] recv: %v", err)
			continue
		}
		e.wireRxPkts.Add(1)
		e.wireRxBytes.Add(uint64(n))
		if v6 {
			e.wireRx6Pkts.Add(1)
		}
		sa := sockaddrFromUDPAddr(from)
		var deadline int64
		rc := C.flclashtier_zt_process_wire_packet(
			&sa,
			unsafe.Pointer(&buf[0]),
			C.uint(n),
			C.int64_t(time.Now().UnixMilli()),
			(*C.int64_t)(unsafe.Pointer(&deadline)),
		)
		if rc != 0 {
			e.coreProcErr.Add(1)
			Warnf("[ZT] processWirePacket rc=%d from %s", int(rc), from.String())
		} else {
			e.coreProcOK.Add(1)
		}
		// Share the returned deadline with backgroundLoop (official client
		// semantics): if the core scheduled something soon, wake the
		// background task runner instead of sleeping until its own tick.
		if deadline > 0 {
			e.bgMu.Lock()
			if e.bgDeadline == 0 || deadline < e.bgDeadline {
				e.bgDeadline = deadline
			}
			e.bgMu.Unlock()
		}
	}
}

// backgroundLoop drives ZT timeouts/retries/path probes.
// It consumes the shared bgDeadline (updated by receiveLoop from
// processWirePacket) so tasks scheduled by inbound packets are honored
// promptly — critical for NAT keepalive and path probing while idle.
func (e *Engine) backgroundLoop() {
	defer e.wg.Done()
	next := int64(0)
	for {
		select {
		case <-e.stopCh:
			return
		default:
		}
		now := time.Now().UnixMilli()
		// Pull in any earlier deadline published by receiveLoop.
		e.bgMu.Lock()
		if e.bgDeadline > 0 && (next == 0 || e.bgDeadline < next) {
			next = e.bgDeadline
		}
		e.bgMu.Unlock()
		if next <= now {
			// Consume any published deadline BEFORE entering the core. The old
			// order (call the core, then zero the field) lost a deadline that was
			// published while the core call was running.
			e.bgMu.Lock()
			e.bgDeadline = 0
			e.bgMu.Unlock()
			var newDeadline int64
			rc := C.flclashtier_zt_process_background_tasks(
				C.int64_t(now),
				(*C.int64_t)(unsafe.Pointer(&newDeadline)),
			)
			if rc != 0 {
				Warnf("[ZT] processBackgroundTasks rc=%d", int(rc))
			}
			next = newDeadline
			// Merge anything published while the core was busy.
			e.bgMu.Lock()
			if e.bgDeadline > 0 && (next == 0 || e.bgDeadline < next) {
				next = e.bgDeadline
				e.bgDeadline = 0
			}
			e.bgMu.Unlock()
		}
		sleepMs := next - time.Now().UnixMilli()
		if sleepMs < 10 {
			sleepMs = 10
		}
		if sleepMs > 1000 {
			sleepMs = 1000
		}
		select {
		case <-e.stopCh:
			return
		case <-time.After(time.Duration(sleepMs) * time.Millisecond):
		}
	}
}

// engineLoop pulls received frames (→ e.frames channel) and refreshes the
// config snapshot (routes/assigned addresses) on every generation change.
func (e *Engine) engineLoop() {
	defer e.wg.Done()
	lastSnap := time.Time{}
	lastRouteLog := ""
	for {
		select {
		case <-e.stopCh:
			return
		default:
		}
		var fr C.flclashtier_zt_frame
		if int(C.flclashtier_zt_frame_pull(&fr)) != 0 {
			data := C.GoBytes(unsafe.Pointer(&fr.data[0]), C.int(fr.len))
			f := Frame{
				Nwid:      uint64(fr.nwid),
				SrcMAC:    uint64(fr.srcMac),
				DstMAC:    uint64(fr.dstMac),
				EtherType: uint16(fr.etherType),
				VlanID:    uint16(fr.vlanId),
				Data:      data,
			}
			select {
			case e.frames <- f:
				e.ztFramesRx.Add(1)
				coldStart.markFirstFrame()
			default:
				// consumer backlog — drop newest, keep the flow moving
				e.framesDropped.Add(1)
			}
			continue
		}
		if time.Since(lastSnap) >= snapRefreshInterval {
			if rl := e.refreshSnapshot(); rl != "" && rl != lastRouteLog {
				Infof("%s", rl)
				lastRouteLog = rl
			}
			lastSnap = time.Now()
		}
		select {
		case <-e.stopCh:
			return
		case <-time.After(framePollInterval):
		}
	}
}

// refreshSnapshot exports the C snapshot when the generation changed and
// rebuilds the route table. Returns a one-line route summary ("" = unchanged).
func (e *Engine) refreshSnapshot() string {
	var cs C.flclashtier_zt_snapshot
	gen := uint64(C.flclashtier_zt_snapshot_export(&cs))

	e.snapMu.RLock()
	curGen := e.gen
	e.snapMu.RUnlock()
	if gen == curGen {
		return ""
	}

	snap := Snapshot{
		Nwid:   uint64(cs.nwid),
		Status: int(cs.status),
		Mac:    uint64(cs.mac),
		MTU:    int(cs.mtu),
	}
	for i := 0; i < int(cs.assignedCount); i++ {
		a := cs.assigned[i]
		if a.family == 4 {
			var b4 [4]byte
			for j := 0; j < 4; j++ {
				b4[j] = byte(a.addr[j])
			}
			snap.Assigned = append(snap.Assigned, AssignedAddr{Addr: netip.AddrFrom4(b4), Bits: int(a.prefixLen)})
		} else if a.family == 6 {
			var b6 [16]byte
			for j := 0; j < 16; j++ {
				b6[j] = byte(a.addr[j])
			}
			snap.Assigned = append(snap.Assigned, AssignedAddr{Addr: netip.AddrFrom16(b6), Bits: int(a.prefixLen)})
		}
	}
	for i := 0; i < int(cs.routeCount); i++ {
		r := cs.routes[i]
		var pfx netip.Prefix
		switch r.family {
		case 4:
			var b4 [4]byte
			for j := 0; j < 4; j++ {
				b4[j] = byte(r.target[j])
			}
			pfx = netip.PrefixFrom(netip.AddrFrom4(b4), int(r.prefixLen))
		case 6:
			var b6 [16]byte
			for j := 0; j < 16; j++ {
				b6[j] = byte(r.target[j])
			}
			pfx = netip.PrefixFrom(netip.AddrFrom16(b6), int(r.prefixLen))
		default:
			continue
		}
		var via netip.Addr
		switch r.family {
		case 4:
			var vb [4]byte
			for j := 0; j < 4; j++ {
				vb[j] = byte(r.via[j])
			}
			if !allZero(vb[:]) {
				via = netip.AddrFrom4(vb)
			}
		case 6:
			var vb [16]byte
			for j := 0; j < 16; j++ {
				vb[j] = byte(r.via[j])
			}
			if !allZero(vb[:]) {
				via = netip.AddrFrom16(vb)
			}
		}
		snap.Routes = append(snap.Routes, Route{Prefix: pfx, Via: via, Flags: uint16(r.flags), Metric: uint16(r.metric)})
	}

	e.netconfRev.Store(uint64(cs.netconfRevision))
	if snap.Status == statusOK && len(snap.Assigned) > 0 {
		// 冷启动时间线：配置到位（有分配地址）是「能访问 i3」的前置条件。
		coldStart.markConfig(uint64(cs.netconfRevision), len(snap.Assigned), len(snap.Routes))
	}
	e.snapMu.Lock()
	e.snap = snap
	e.gen = gen
	e.snapMu.Unlock()

	if snap.Status == statusOK && snap.Nwid != 0 {
		e.routes.Set(snap.Routes)
		if len(snap.Routes) > 0 {
			// 只有「网络 OK 且路由非空」才刷新 lastKnown：换网掉线期间不会用
			// 一份空表把历史覆盖掉。
			e.lastRoutes.Set(snap.Routes)
		}
	} else {
		e.routes.Clear()
	}
	return fmt.Sprintf("[ZT] config op=%d status=%d rev=%d mac=%012x assigned=%d routes=%d",
		int(cs.operation), snap.Status, uint64(cs.netconfRevision), snap.Mac, len(snap.Assigned), len(snap.Routes))
}

func allZero(b []byte) bool {
	for _, v := range b {
		if v != 0 {
			return false
		}
	}
	return true
}

// ---- helpers (stdlib only; no x/sys) ----

func isClosedErr(err error) bool {
	return errors.Is(err, os.ErrClosed) || errors.Is(err, net.ErrClosed)
}

func isTimeoutErr(err error) bool {
	var ne net.Error
	return errors.As(err, &ne) && ne.Timeout()
}

// sockaddrFromUDPAddr builds a C sockaddr_storage from a *net.UDPAddr.
// sin_port is already network byte order — write high byte first, NEVER htons
// (M1-3 root cause: double byte-swap corrupted peer ports).
func sockaddrFromUDPAddr(addr *net.UDPAddr) C.struct_sockaddr_storage {
	var sa C.struct_sockaddr_storage
	b := unsafe.Slice((*byte)(unsafe.Pointer(&sa)), 128)
	for i := range b {
		b[i] = 0
	}
	if v4 := addr.IP.To4(); v4 != nil {
		b[0] = 2 // AF_INET
		port := uint16(addr.Port)
		b[2] = byte(port >> 8)
		b[3] = byte(port & 0xff)
		copy(b[4:8], v4)
	} else {
		v6 := addr.IP.To16()
		b[0] = 10 // AF_INET6
		port := uint16(addr.Port)
		b[2] = byte(port >> 8)
		b[3] = byte(port & 0xff)
		copy(b[8:24], v6)
	}
	return sa
}

// ---- [ZT-SOCKET] 物理通道自愈（2026-11-17 现场驱动）----
//
// 现场：手机从办公室 WiFi 走到楼梯间切蜂窝、再回来，ZT 的 UDP socket 仍绑着
// 旧的本地端口 / 旧 NAT 映射。短时间切换（映射未过期）能自己恢复；一旦离开
// 久到 NAT 映射过期就再也打不了洞：i3 侧 `zerotier-cli peers` 一直挂着过期的
// DIRECT 状态（假在线），实测 ping 0/20、3 分钟零收包，只能重启 App 才能恢复。
//
// 两条自愈路径：
//  1. 主动：RebuildSocket 热替换物理 socket（node / identity / 成员状态 / 路由
//     全部保留，不需要重新授权，也不碰 TUN）。
//  2. 被动：socketWatchdog 检测「有出站、零入站」的僵死通道，自动重建一次。
//
// 判据特意选「有出站但零入站」而不是「零入站」：熄屏 / 无流量时本来就收不到
// 包，单看零入站会误伤。

const (
	socketWatchInterval = 5 * time.Second
	socketDeadTimeout   = 60 * time.Second // 连续 60 秒零入站且期间有出站 → 判死
	socketFixMinGap     = 60 * time.Second // 两次自愈的最小间隔，防风暴
	socketFixMax        = 10               // 单个 engine 生命周期内的自愈上限

	// socketRecoveryWindow 是重建后观察“物理接收是否恢复”的窗口。
	// 重建成功只说明 bind+protect+换 fd 成功，不代表链路恢复。
	socketRecoveryWindow = 30 * time.Second

	// 数据面僵死（frames frozen）：物理层还在收包，但送进 overlay 的业务帧
	// 拿不到任何回帧。2026-11-19 实机：WiFi→蜂窝后旧 socket 的 sendto 被
	// 静默丢弃，而对端 / 根服务器的 keepalive 照样收得进来（wire rx 每 10s
	// 还在涨），于是「有出站、零入站」永远判不到。
	//
	// 出站需求只看 SendFrame 成功次数（真正的业务帧），不看 keepalive：否则
	// 手机静置、没有 overlay 流量时也会被当成僵死，导致无休止地重启。
	socketFrameStallTimeout   = 20 * time.Second
	socketFrameStallMinGap    = 30 * time.Second // 两次数据面自愈的最小间隔
	socketFrameStallMax       = 3                // 单个 engine 生命周期内的自愈上限
	socketFrameStallMinFrames = 3                // 至少送过这么多帧才算“确实在等回应”

	// 换 socket 无效时的下一档：重建整个 ZT Node（真正的 node_delete +
	// node_new，Engine 指针与 frames channel 保持不变，所以 flow router
	// 不用重建）。2026-11-19 实机证据：rebind 之后 frames 仍可冻结 39~80s，
	// 而完整进程重启（= 重建 node）立刻恢复。
	//
	// ⚠️ 这些数值是初始实验值，未实测校准（设备侧没有可对照的数据）。
	socketFrameNodeRestartFrozenFor = 45 * time.Second  // 冻结超过这么久才升级
	socketFrameNodeRestartMinGap    = 120 * time.Second // 两次 node 重建的最小间隔
	socketFrameNodeRestartMax       = 2                 // 单个 engine 生命周期内的上限
)

// 链路健康判定值定义在 status.go（无 build tag，nocgo 构建也要用）。
// 判定**逻辑**只在 watchdog 的 checkSocketHealth 里实现一次，
// GetRuntimeStatus 直接读结果，Dart 侧不得重复实现阈值。

// SocketGen 返回当前物理 socket 世代号（bind 之前为 0）。
func (e *Engine) SocketGen() uint64 { return e.socketGen.Load() }

// NodeGen 返回 ZT Node 被创建的次数（1 = 首次启动，2+ = 中途重建过）。
func (e *Engine) NodeGen() uint64 { return e.nodeGen.Load() }

// nodeRestartStats 返回（为数据面僵死重建 node 的次数, 上限）。
func (e *Engine) nodeRestartStats() (restarts, max int) {
	e.wdMu.Lock()
	defer e.wdMu.Unlock()
	return e.wdNodeRestarts, socketFrameNodeRestartMax
}

// LinkStats 是网络页需要的链路层视图。
//
// 判定字符串来自 watchdog 每 5s 的采样结果（同一套常量、同一处实现），
// SilentMs / WireTxSinceRx 用同一批 wd 字段实时重算，所以两次采样之间也能
// 看到数字在动。watchdog 还没采样过（引擎刚起 <socketWatchInterval）时
// Health = unknown、两个指针为 nil —— 页面必须显示「—」，不能用 0 冒充。
type LinkStats struct {
	Health        string
	SilentMs      *int64
	WireTxSinceRx *uint64
	WireRxPkts    uint64
	// 数据面视角（ZT 帧）：帧多久没前进了、为此重建过几次 socket。
	// FramesFrozenMs 不因 socket 重建而清零——上层靠它决定要不要重启核心。
	FramesFrozenMs *int64
	FrameStalls    *int
	// ZT Node 世代与为数据面僵死重建 node 的次数（诊断用：socketGen 涨而
	// nodeGen 不动 = 只换了 socket，node 从没重建）。
	NodeGen      uint64
	NodeRestarts *int
}

func (e *Engine) linkStats(now time.Time) LinkStats {
	stats := LinkStats{Health: healthUnknown, WireRxPkts: e.wireRxPkts.Load()}
	rebuilding := e.rebuilding.Load()
	if rebuilding {
		stats.Health = healthRebuilding
	}
	txDemand := e.sendDemand() // 与 watchdog 同一口径：失败也算出站需求

	e.wdMu.Lock()
	defer e.wdMu.Unlock()
	if e.wdLastRxAt.IsZero() {
		return stats
	}
	silent := now.Sub(e.wdLastRxAt).Milliseconds()
	if silent < 0 {
		silent = 0
	}
	txSinceRx := txDemand - e.wdTxAtRx
	if !rebuilding && e.wdHealth != "" {
		stats.Health = e.wdHealth
	}
	stats.SilentMs = &silent
	stats.WireTxSinceRx = &txSinceRx
	if !e.wdFrameAt.IsZero() {
		frozen := now.Sub(e.wdFrameAt).Milliseconds()
		if frozen < 0 {
			frozen = 0
		}
		stalls := e.wdFrameStalls
		stats.FramesFrozenMs = &frozen
		stats.FrameStalls = &stalls
	}
	restarts := e.wdNodeRestarts
	stats.NodeGen = e.nodeGen.Load()
	stats.NodeRestarts = &restarts
	return stats
}

// socketStats 返回（自愈尝试次数, socket 重建成功次数, 上限）。
// 尝试 = watchdog 发起重建的次数；重建成功 = RebuildSocket 返回 nil 的次数。
// ⚠️ 重建成功**不等于**链路恢复，后者看 linkRecovery()。
func (e *Engine) socketStats() (attempts, rebuilds, max int) {
	e.wdMu.Lock()
	defer e.wdMu.Unlock()
	return e.wdFixes, e.wdFixOK, socketFixMax
}

// PeerSnapshot is the whole peer-plane answer: the rows plus whether the core
// had more rows than the wrapper's fixed capacity.
type PeerSnapshot struct {
	Peers     []PeerStatus
	Known     bool // false = no live node / query failed → 未知，不是“0 个”
	Truncated bool // true = there were more peers than we copied
	Total     int  // real core count when truncated, else len(Peers)
}

// PeerSnapshot 拉一次 ZT_Node_peers() 快照。
func (e *Engine) PeerSnapshot() PeerSnapshot {
	var raw C.flclashtier_zt_peer_list
	if C.flclashtier_zt_peers_export(&raw) != 1 || raw.ok != 1 {
		return PeerSnapshot{}
	}
	n := int(raw.count)
	if n > len(raw.peers) {
		n = len(raw.peers)
	}
	peers := make([]PeerStatus, 0, n)
	nowMs := time.Now().UnixMilli()
	for i := 0; i < n; i++ {
		p := raw.peers[i]
		paths := make([]PathStatus, 0, int(p.pathDetailCount))
		for j := 0; j < int(p.pathDetailCount) && j < len(p.pathDetail); j++ {
			d := p.pathDetail[j]
			ps := PathStatus{
				Addr:            C.GoString(&d.addr[0]),
				Port:            uint16(d.port),
				Family:          int(d.family),
				Scope:           int(d.scope),
				Preferred:       d.preferred != 0,
				LocalSocket:     uint64(d.localSocket),
				LocalPort:       uint32(d.localPort),
				LastSendAtMs:    int64(d.lastSendMs),
				LastReceiveAtMs: int64(d.lastReceiveMs),
				TxAgeMs:         -1,
				RxAgeMs:         -1,
			}
			if ps.LastSendAtMs > 0 {
				ps.TxAgeMs = nowMs - ps.LastSendAtMs
			}
			if ps.LastReceiveAtMs > 0 {
				ps.RxAgeMs = nowMs - ps.LastReceiveAtMs
			}
			paths = append(paths, ps)
		}
		peers = append(peers, PeerStatus{
			Address:   formatNodeAddress(uint64(p.address)),
			LatencyMs: int(p.latencyMs),
			Version:   formatPeerVersion(int(p.versionMajor), int(p.versionMinor), int(p.versionRev)),
			Role:      peerRoleString(int32(p.role)),
			// Path 固定 unknown：见 status.go 里 PeerPathUnknown 的说明——
			// core 的 C API 不提供可靠的 direct/relay 证据。
			Path:            PeerPathUnknown,
			PathCount:       int(p.pathCount),
			PreferredPaths:  int(p.preferredPaths),
			PathsWithRx:     int(p.pathsWithRx),
			LastReceiveAtMs: int64(p.lastReceiveMs),
			LastSendAtMs:    int64(p.lastSendMs),
			PathsOmitted:    int(p.pathsOmitted),
			Paths:           paths,
		})
	}
	snap := PeerSnapshot{Peers: peers, Known: true, Total: len(peers)}
	if raw.truncated == 1 {
		snap.Truncated = true
		if int(raw.peerCount) > snap.Total {
			snap.Total = int(raw.peerCount)
		}
	}
	return snap
}

// RebuildSocket 关闭当前物理 UDP socket，在同一本地端口重新 bind、重新
// protect，并把新 fd 交给 ZT core。
//
// 为什么换 fd 能抵达 core：C wrapper 把物理 fd 放在全局
// （flclashtier_zt_set_socket_fd），发包路径不依赖每个 Path 的 localSocket
// 取值，所以替换全局 fd 后后续所有 wirePacketSendFunction 都从新 socket 出去。
func (e *Engine) RebuildSocket(reason string) (err error) {
	// 事实记录：只写在返回时——「准备执行」不能写成「已经执行」。
	prevGen := e.socketGen.Load()
	defer func() { ztLogRebind(reason, prevGen, e.socketGen.Load(), err) }()

	if !e.rebuilding.CompareAndSwap(false, true) {
		return errors.New("socket rebuild already in progress")
	}
	defer e.rebuilding.Store(false)

	e.mu.Lock()
	if e.state != StateRunning {
		st := e.state
		e.mu.Unlock()
		return fmt.Errorf("engine not running (state=%s)", st)
	}
	protect := e.protectFn
	old := e.udpConn.Swap(nil) // receiveLoop 见到 nil 会等待新 conn
	port := cfgPort(e.cfg)
	e.mu.Unlock()

	if old != nil {
		if la, ok := old.LocalAddr().(*net.UDPAddr); ok && la.Port != 0 {
			port = la.Port
		}
		_ = old.Close()
	}

	conn, err := bindPort(port)
	if err != nil {
		// 端口可能仍被内核短暂占用：交给 watchdog 下一轮再试。
		Warnf("[ZT-SOCKET] rebind port %d failed: %v", port, err)
		return fmt.Errorf("rebind UDP port %d: %w", port, err)
	}
	fd, err := socketFd(conn)
	if err != nil {
		_ = conn.Close()
		return fmt.Errorf("udpConn.SyscallConn: %w", err)
	}
	if protect != nil && !protect(fd) {
		_ = conn.Close()
		return fmt.Errorf("protect(fd=%d) failed on rebind: socket would loop back into our own TUN", fd)
	}
	C.flclashtier_zt_set_socket_fd(C.int(fd))
	e.udpConn.Store(conn)
	// IPv6 侧跟着一起换：旧 fd 绑在失效网络上时，v6 的 NAT 映射同样会死。
	if old6 := e.udpConn6.Swap(nil); old6 != nil {
		_ = old6.Close()
	}
	e.attachSocket6(port, protect)
	gen := e.socketGen.Add(1)
	// 换网后 core 仍握着对端的旧路径：对端端点没变，路径看起来还有效，于是它
	// 继续往死路发、不做 rendezvous，直到 ZT 内部路径过期（~243s，真机实证
	// 241s 完全吻合）。
	//
	// 0.9.20 起不再一上来就硬 reset（0.9.15–0.9.19 的行为）：硬 reset 把 lr 清零，
	// 下一轮 doPingAndKeepalive 会直接删掉 path 对象、**端点地址一起忘掉**。蜂窝是
	// 端口限制型 NAT，换网后 2 s 那次 ECHO 丢在过渡网络上就再没有第二次机会，只能
	// 等 243 s 过期（2026-11-26 实机 4m11s 正是这个）。改成「软探测爆发 → 硬 reset 兜底」。
	e.logPeerPaths("before-reprobe")
	// T2 观测补丁：rebind 行必须带「绑到哪张网」（H1 的判据）。
	// net= 来自 Kotlin 侧推上来的 PhysicalNetworkTracker 状态（ztNetState），
	// 时序上 protectAndBind 刚在这次 rebind 里跑过，所以这一行描述的就是本次绑定；
	// 精确到每一次 attempt 的记录在 app-diag.log 的 zt-bind 条目里（Kotlin 同步写）。
	NoteRebind(gen)
	e.startPathRecovery(gen)
	Infof("[ZT-SOCKET] rebind gen=%d addr=%s fd=%d reason=%q %s peerRx=%s",
		gen, conn.LocalAddr().String(), fd, reason, AppNetLine(), e.PeerRxDigest())
	e.DiagSnapshot("socket-rebind")
	return nil
}

// ---- 换网后的路径级自愈：软探测优先，硬重置兜底（0.9.20）----
// 软探测节奏：1.5 s x 6 = 约 9 s。**间隔**决定「网络一旦可用、多久被发现」；
// 总时长只决定何时把这轮交给上层阶梯（Dart T+10/18/26 s 会再次 rebind，每次 rebind
// 重新起一轮）。var 而非 const：单测要把节奏压到毫秒级。
var (
	pathReprobeInterval = 1500 * time.Millisecond
	pathReprobeAttempts = 6
)

// startPathRecovery 在 rebind 之后做两件事，顺序是「先让对端认识我们，再打自己的洞」：
//
//  1. 经 root 转发一次 HELLO（rehello）：把**新的公网端点**告诉所有对端。
//     换网后本地 ECHO 往往打不通 —— 两端都在端口限制型 NAT 后面，对端只放行
//     它此前发往的 IP:端口，我们的新源端口在它的 NAT 上就被丢了（2026-11-26
//     实测：6 次 ECHO 全死、wire tx 在涨 rx 为零）。ZT 自己这条被限速到
//     ≤1 次 / 60 s（ZT_PEER_PING_PERIOD），实测恢复时间正好是一个 60 s 周期（71 s）。
//  2. 每 1.5 s 对每个记住的端点补一次 ECHO（不清 lr、不丢端点），共 6 次；
//     帧一前进立即停。
//
// 刻意**不再**在爆发末尾做硬 reset（0.9.15–0.9.20 的行为）：它把 lr 清零，下一轮
// doPingAndKeepalive 删掉 path、端点地址一起忘掉，正好抵消第 1 步的成果。真正的
// 下一档是 Dart 阶梯的 node 重建（T+34 s）；手动「重建路径」走 ForcePathReset()。
//
// 每次 rebind 起一轮；旧轮次在下一次 tick 看到 socketGen 变了就自行退出。
func (e *Engine) startPathRecovery(gen uint64) {
	mark := e.ztFramesRx.Load()
	go func() {
		if e.getState() != StateRunning || e.SocketGen() != gen {
			return
		}
		helloed := int(C.flclashtier_zt_rehello_peers())
		e.pathRehellos.Add(1)
		Infof("[ZT-PATH] relayed HELLO via root: peers=%d gen=%d (peers learn our new endpoint)", helloed, gen)
		for attempt := 1; attempt <= pathReprobeAttempts; attempt++ {
			if e.getState() != StateRunning || e.SocketGen() != gen {
				return
			}
			if e.ztFramesRx.Load() != mark {
				Infof("[ZT-PATH] frames advancing after %d soft reprobes (gen=%d)", attempt-1, gen)
				return
			}
			probes := int(C.flclashtier_zt_reprobe_peer_paths(0))
			e.pathReprobes.Add(1)
			Infof("[ZT-PATH] soft reprobe %d/%d gen=%d probes=%d peerRx=%s (endpoint memory kept)",
				attempt, pathReprobeAttempts, gen, probes, e.PeerRxDigest())
			if attempt < pathReprobeAttempts {
				time.Sleep(pathReprobeInterval)
			}
		}
		if e.getState() != StateRunning || e.SocketGen() != gen || e.ztFramesRx.Load() != mark {
			return
		}
		Infof("[ZT-PATH] soft burst exhausted (gen=%d): escalation left to the ladder (node restart at T+34s)", gen)
	}()
}

// ForcePathReset 手动硬重置 peer 路径（清 lr、丢端点），仅供诊断和将来的「重建路径」
// 按钮使用：换网自愈里已停用（见 startPathRecovery 的注释）。
func ForcePathReset(reason string) error {
	e := currentEngine()
	if e == nil || e.getState() != StateRunning {
		return errors.New("engine not running")
	}
	if rc := int(C.flclashtier_zt_reset_peer_paths(0)); rc != 0 {
		return fmt.Errorf("reset peer paths: rc=%d", rc)
	}
	e.pathHardResets.Add(1)
	Infof("[ZT-PATH] manual hard reset (reason=%q)", reason)
	e.logPeerPaths("after-manual-reset")
	return nil
}

// cfgPort 与 start() 的端口选择保持一致。
func cfgPort(cfg Config) int {
	if cfg.Port == 0 {
		return DefaultPort
	}
	return cfg.Port
}

// sendDemand 统计「本机想发出去」的次数：成功 + 各类失败。
//
// 为什么不能只看成功数：Android 换网（WiFi↔蜂窝）后旧 UDP socket 的
// sendto 会直接失败（ENETUNREACH 等），只有 err 计数在动、ok 计数冻结。
// 若用 ok 当需求，watchdog 会把这种「发不出去」判成 idle（无出站需求），
// 永远不重建 —— 2026-11-19 实测换到蜂窝后 4 分钟不自愈就是这个原因。
func (e *Engine) sendDemand() uint64 {
	_, ok, eagain, enobufs, other := e.DataPathCounters()
	return ok + eagain + enobufs + other
}

// RebuildActiveSocket 让当前运行的 Engine 立刻换一个物理 UDP socket。
//
// Android 的 UDP socket 跟随创建时的默认网络：换网后旧 fd 既发不出去也
// 收不到，只能重建。Dart 侧在 connectivityChanged 时主动调用；
// watchdog 的「零入站」判定是兜底。没有运行中的 Engine 时返回 nil。
func RebuildActiveSocket(reason string) error {
	e := currentEngine()
	if e == nil {
		return nil
	}
	if e.getState() != StateRunning {
		return nil
	}
	return e.RebuildSocket(reason)
}

// ErrNodeRestartRateLimited 表示换网触发的 node 重建被限速跳过（调用方应退回
// 只换 socket），与「重建失败」区分开。
var ErrNodeRestartRateLimited = errors.New("node restart rate-limited (45s window)")

// RestartActiveNodeForNetworkChange 在**物理网络变化**时重建整个 ZT Node。
//
// 为什么要重建 node 而不只是换 socket（2026-11-25 真机 + i3 抓包实证）：
//
//	冷启动（新 node、没有任何 peer path）连上 ZT 只要 <30s；
//	而换网后要 4 分钟才恢复。差别不在 socket，而在**对端路径**：
//	换网前节点和 i3 之间有一条「有效」路径（i3 的端点压根没变），
//	节点于是继续往那条死路发，不会去做 rendezvous/HELLO；
//	只有等路径 lastReceive 过期（ZT 内部 ~2-4 分钟）才会重新打洞。
//	新 node 没有历史路径 → 立刻 rendezvous → 秒级建立（含 IPv6 直连）。
//
// 所以换网时直接把路径清干净 = 人为制造一次「冷启动」。
// 限速：45s 内最多一次（换网回调可能连发好几次），并且只在 RUNNING 时做。
func RestartActiveNodeForNetworkChange(reason string) error {
	e := currentEngine()
	if e == nil {
		return nil
	}
	if e.getState() != StateRunning {
		return nil
	}
	if !e.markNetworkNodeRestart() {
		// 必须让调用方知道「没做」，否则 Dart 会当成成功、跳过 socket 兜底
		// （2026-11-25 评审指出的假成功）。
		return ErrNodeRestartRateLimited
	}
	return e.RestartNode(reason)
}

// socketWatchdog 每 5 秒采样一次物理层计数，发现「有出站、零入站」超过
// socketDeadTimeout 就重建 socket。
func (e *Engine) socketWatchdog() {
	defer e.wg.Done()
	t := time.NewTicker(socketWatchInterval)
	defer t.Stop()
	for {
		select {
		case <-e.stopCh:
			return
		case <-t.C:
			now := time.Now()
			e.checkSocketHealth(now)
			e.diagPeriodic(now)
		}
	}
}

// judgeSocketHealth 是链路健康的唯一判据。阈值全部来自上面的 watchdog
// 常量，本函数不含新的魔法数，也不被 Dart 重复实现。
//
//	rebuilding  重建进行中（优先级最高）
//	sampled     watchdog 是否已经采过样（wdLastRxAt 非零）
//	silent      距上次入站的时长
//	txSinceRx   这段时间里发出去的包数
//	fixes       已尝试的自愈次数
//	fixGap      距上次自愈的间隔；负数 = 从未自愈过
//
// 返回 healthUnknown / healthIdle / healthOK / healthStalled，以及
// healthRebuilding（这里同时表示“已判死且此刻允许重建”，由调用方执行）。
func judgeSocketHealth(rebuilding, sampled bool, silent time.Duration, txSinceRx uint64, fixes int, fixGap time.Duration) string {
	switch {
	case rebuilding:
		return healthRebuilding
	case !sampled:
		return healthUnknown
	case txSinceRx == 0:
		// 没有出站需求（熄屏 / 无流量）：单看零入站不能判死
		return healthIdle
	case silent < socketDeadTimeout:
		return healthOK
	case fixes >= socketFixMax:
		return healthStalled
	case fixGap >= 0 && fixGap < socketFixMinGap:
		return healthStalled // 已判死，但自愈间隔未到
	default:
		return healthRebuilding // 已判死且允许重建
	}
}

func (e *Engine) checkSocketHealth(now time.Time) {
	if e.rebuilding.Load() {
		e.setHealth(healthRebuilding)
		return
	}
	// node 重建进行中：teardown 已关掉 socket，帧/入站计数在这段时间没有
	// 意义，再判一次只会产生噪声并可能叠加第二次重建。
	if e.restarting.Load() {
		e.setHealth(healthRebuilding)
		return
	}
	rx := e.wireRxPkts.Load()
	txDemand := e.sendDemand() // 失败也算需求，见 sendDemand 注释
	coldStart.expireIfStale(now)

	e.wdMu.Lock()
	// 采样循环可能被系统挂起（Android Doze / 长时间后台）：两次采样间隔远超
	// 正常周期就说明这段时间根本没有观测，不能拿旧的 wdLastRxAt 去判
	// “静默了三小时”。复位基线、健康值回到 unknown，下一轮重新采样。
	gap := time.Duration(-1)
	if !e.wdLastSample.IsZero() {
		gap = now.Sub(e.wdLastSample)
	}
	e.wdLastSample = now
	if gap > 3*socketWatchInterval {
		e.wdLastRxPkt = rx
		e.wdLastRxAt = now
		e.wdTxAtRx = txDemand
		e.wdHealth = healthUnknown
		e.wdMu.Unlock()
		return
	}
	if e.handleEgressStallLocked(now) {
		// 出向路径已判死并处置（内部已解锁）。
		return
	}
	if e.handleConfigStallLocked(now) {
		// 配置卡死已处置（内部已解锁）。
		return
	}
	e.evalRecoveryLocked(rx, now)
	if e.handleFrameStallLocked(e.ztFramesRx.Load(), e.ztFramesTx.Load(), now) {
		// 数据面僵死已处理（内部已解锁并可能重建 socket）。这种僵死的特征
		// 恰恰是「入站一直在涨」，继续走下面的入站判据只会判成健康。
		return
	}
	if rx > e.wdLastRxPkt || e.wdLastRxAt.IsZero() {
		e.wdLastRxPkt = rx
		e.wdLastRxAt = now
		e.wdTxAtRx = txDemand
		e.wdHealth = healthOK
		e.wdMu.Unlock()
		return
	}
	silent := now.Sub(e.wdLastRxAt)
	txSinceRx := txDemand - e.wdTxAtRx
	fixGap := time.Duration(-1)
	if !e.wdLastFix.IsZero() {
		fixGap = now.Sub(e.wdLastFix)
	}
	fixes := e.wdFixes
	health := judgeSocketHealth(false, true, silent, txSinceRx, fixes, fixGap)
	if health != healthRebuilding {
		e.wdHealth = health
		e.wdMu.Unlock()
		return
	}

	e.wdLastFix = now
	e.wdFixes++        // 尝试次数：重建成不成功都先计，成功数在下面单独计
	e.wdLastRxAt = now // 给重建后的新 socket 一个完整观察窗口
	e.wdTxAtRx = txDemand
	e.wdHealth = healthRebuilding
	e.wdMu.Unlock()

	Warnf("[ZT-SOCKET] watchdog: no inbound for %s while %d outbound packets were sent -> rebuilding socket (fix #%d)",
		silent.Round(time.Second), txSinceRx, fixes+1)
	if err := e.RebuildSocket("watchdog: inbound stalled"); err != nil {
		Warnf("[ZT-SOCKET] watchdog rebuild failed: %v", err)
		e.setHealth(healthStalled)
		return
	}
	e.wdMu.Lock()
	e.wdFixOK++
	// 重建成功 ≠ 链路恢复：开一个观察窗口，等新的 UDP 入站来确认。
	e.wdRecoveryGen = e.socketGen.Load()
	e.wdRecoveryRxBase = e.wireRxPkts.Load()
	e.wdRecoveryUntil = time.Now().Add(socketRecoveryWindow)
	e.wdRecoveryDone = false
	e.wdRecoveryState = "pending"
	e.wdMu.Unlock()
}

// evalRecoveryLocked 判定上一次 socket 重建是否真的让物理层恢复。
// 调用方必须持有 wdMu。
func (e *Engine) evalRecoveryLocked(rx uint64, now time.Time) {
	if e.wdRecoveryDone || e.wdRecoveryUntil.IsZero() {
		return
	}
	if rx > e.wdRecoveryRxBase {
		e.wdRecoveryDone = true
		e.wdRecoveryState = "recovered"
		e.wdRecoveryOK++
		return
	}
	if now.After(e.wdRecoveryUntil) {
		e.wdRecoveryDone = true
		// 无入站证据 ≠ 恢复失败：记录 inconclusive，不计入失败。
		e.wdRecoveryState = "inconclusive"
		e.wdRecoveryInconclusive++
	}
}

// linkRecovery 返回上一次重建后的恢复确认状态与计数。
func (e *Engine) linkRecovery() (state string, recovered, inconclusive int) {
	e.wdMu.Lock()
	defer e.wdMu.Unlock()
	state = e.wdRecoveryState
	if state == "" {
		state = "none"
	}
	return state, e.wdRecoveryOK, e.wdRecoveryInconclusive
}

func (e *Engine) setHealth(health string) {
	e.wdMu.Lock()
	e.wdHealth = health
	e.wdMu.Unlock()
}
