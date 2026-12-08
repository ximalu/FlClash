package zerotier

import (
	"fmt"
	"sync"
	"time"
)

// RuntimeStatus is a point-in-time view of the ZeroTier runtime.
// Runtime liveness is supplied by the platform-specific implementation;
// Android/cgo reads the live Engine, while non-cgo builds report STOPPED.
//
// 未知 vs 零值（2026-11-18 评审）：凡是我们“拿不到”的数一律用 nil 指针 /
// 省略 key / "unknown" 字符串表达，不允许用 0 冒充。UI 拿到 null 就显示「—」。
type RuntimeStatus struct {
	State       string `json:"state"`
	NodeAddress string `json:"nodeAddress"`
	IPv4        string `json:"ipv4,omitempty"`
	Routes      int    `json:"routes"`
	NetworkID   string `json:"networkId,omitempty"`

	// UpdatedAt 是本快照的生成时间（unix ms）。UI 用它判断数据是否过期：
	// 超过若干个轮询周期没拿到新快照，就必须当未知处理，不能把旧读数当“现在”。
	UpdatedAt int64 `json:"updatedAt"`

	// ---- 链路层：判据只存在于 engine.go 的 watchdog（同一套常量） ----
	LinkHealth    string  `json:"linkHealth"` // ok | idle | stalled | rebuilding | unknown
	SilentForMs   *int64  `json:"silentForMs,omitempty"`
	WireTxSinceRx *uint64 `json:"wireTxSinceRx,omitempty"`
	WireRxPkts    *uint64 `json:"wireRxPkts,omitempty"`

	// WireRxBytes / WireTxBytes：ZT wire 层累计字节（不含代理流量）。
	// 给累计值而不是速率——速率由 UI 用两次采样差值算，避免两边各造
	// 一套滑动窗口互相打架。
	WireRxBytes *uint64 `json:"wireRxBytes,omitempty"`
	WireTxBytes *uint64 `json:"wireTxBytes,omitempty"`

	// ---- 数据面（ZT 帧）僵死 ----
	// FramesFrozenMs：距业务帧最后一次前进的时长。物理层可能还在收 keepalive，
	// 所以 LinkHealth 会显示 ok 而这里已经很大——两者不一致就是换网僵死的特征。
	// 它不因 socket 重建而清零：上层（SetupAction）据此把核心整个重启一次。
	FramesFrozenMs *int64 `json:"framesFrozenMs,omitempty"`
	FrameStalls    *int   `json:"frameStalls,omitempty"`

	// ---- 物理 socket / 自愈 ----
	UDPPort   *int    `json:"udpPort,omitempty"`
	SocketGen *uint64 `json:"socketGen,omitempty"`
	// NodeGen：C 侧 ZT Node 被创建的次数（1 = 首次启动）。与 SocketGen 分开
	// 看才能区分「只换了 socket」和「真的重建了 node」——2026-11-19 实机
	// 日志里 socketGen 涨到 20 而 node / 业务帧始终没恢复。
	NodeGen *uint64 `json:"nodeGen,omitempty"`
	// NodeRestarts：为数据面僵死重建 ZT Node 的次数（watchdog 升级档）。
	NodeRestarts     *int `json:"nodeRestarts,omitempty"`
	SelfHealAttempts *int `json:"selfHealAttempts,omitempty"` // 发起重建的次数
	// SocketRebuildSuccesses = RebuildSocket 返回 nil 的次数（fd 换成）。
	// **不等于链路恢复**，强区分：恢复看 LinkRecovery*。
	SocketRebuildSuccesses *int `json:"socketRebuildSuccesses,omitempty"`
	SelfHealMax            *int `json:"selfHealMax,omitempty"`

	// 重建后的链路恢复确认（观察窗口 socketRecoveryWindow = 30s）：
	// none（从未重建）/ pending / confirmed / timeout
	// 四态：none / pending / recovered / inconclusive（failed 当前永不产生，
	// 因为 ZT 层没有主动验证手段）。inconclusive **不计入**失败次数。
	LinkRecovery             string `json:"linkRecovery,omitempty"`
	LinkRecoveryRecovered    *int   `json:"linkRecoveryRecovered,omitempty"`
	LinkRecoveryInconclusive *int   `json:"linkRecoveryInconclusive,omitempty"`

	// Peers：nil = 拿不到（没有活节点 / core 返回 NULL）→ 未知；
	// 空切片 = 确实没有对端（ZT peer 是懒建立的，不是故障）。
	Peers []PeerStatus `json:"peers"`

	// PeersTruncated = 核心报的对端数超过包装层容量（64），列表被截断；
	// PeersTotal 是核心报的真实数量（未截断时为 0，看 len(Peers)）。
	PeersTruncated bool `json:"peersTruncated,omitempty"`
	PeersTotal     int  `json:"peersTotal,omitempty"`

	// ZTNeighborIPs 是本机最近真正打过交道的 ZT 地址（ARP 邻居表，120s 过期）。
	// 客户端无法枚举网络成员 IP，这是唯一诚实的“已知地址”来源；
	// nil = 不可用（没有 adapter / 引擎未运行），空切片 = 目前没有已知地址。
	ZTNeighborIPs []string `json:"ztNeighborIps"`

	// LastError 只记录 StartEngine 的致命失败（见 recordStartError）。
	// 不从日志解析，也不把运行期 watchdog 的可重试失败算进来。
	LastError   string `json:"lastError,omitempty"`
	LastErrorAt int64  `json:"lastErrorAt,omitempty"`

	// Data-path diagnostics. These exist so a slow ZeroTier link can be
	// attributed to a specific stage instead of guessed at:
	//   framesDroppedC  — C ring queue full (oldest frame dropped)
	//   framesDroppedGo — Go frames channel full (newest frame dropped)
	//   wireSend*       — physical sendto() outcomes by errno class
	//   udpRcvBuf/SndBuf— buffers the kernel actually granted
	FramesDroppedC  uint64 `json:"framesDroppedC,omitempty"`
	FramesDroppedGo uint64 `json:"framesDroppedGo,omitempty"`
	WireSendOK      uint64 `json:"wireSendOk,omitempty"`
	WireSendEAGAIN  uint64 `json:"wireSendEagain,omitempty"`
	WireSendENOBUFS uint64 `json:"wireSendEnobufs,omitempty"`
	WireSendOther   uint64 `json:"wireSendOther,omitempty"`
	UDPRcvBuf       int    `json:"udpRcvBuf,omitempty"`
	UDPSndBuf       int    `json:"udpSndBuf,omitempty"`
}

// Peer path values. `relay` is defined but deliberately never produced yet:
// the C API gives us no reliable evidence of relayed vs direct (see
// PeerStatus.Path).
const (
	PeerPathDirect  = "direct"
	PeerPathRelay   = "relay"
	PeerPathUnknown = "unknown"
)

// Link health values — the single vocabulary shared by watchdog and status.
// The *judgement* lives only in engine.go (checkSocketHealth), so the Dart
// side never re-implements the thresholds.
const (
	healthUnknown    = "unknown"    // watchdog has not sampled yet (<5s after start)
	healthOK         = "ok"         // inbound seen within the sampling window
	healthIdle       = "idle"       // no inbound and no outbound demand: cannot judge
	healthStalled    = "stalled"    // outbound > 0 and silent >= socketDeadTimeout
	healthRebuilding = "rebuilding" // physical socket rebuild in flight
)

// PeerStatus is one row of the 网络 page 对端连接 list.
//
// ⚠️ Path 目前**恒为 unknown**，这是有意为之：core 的 C API 无法证明
// direct/relay。证据链（读自 ZeroTier 1.16.2 源码）：
//   - ZT_PeerPhysicalPath.trustedPathId 来自**本地** trusted-path 配置
//     （Node.cpp: getOutboundPathTrust(address)），它不是 relay 标记。
//   - core 自己的 CLI 只有在 TCP fallback 隧道建立、或“没有 preferred
//     路径”时才打印 RELAY（one.cpp）。
//   - preferred 只要求路径年轻于 ZT_PEER_PATH_EXPIRATION，不要求它真的
//     在收包——2026-11-17 现场 i3 侧显示 DIRECT 但 ping 0/20 就是反例。
//   - 中继场景下对端的路径地址其实是中继的地址，lastReceive 也会很新，
//     用收包时间反推同样会误判成 direct。
//
// 所以这一列宁可显示「—」。PreferredPaths / PathsWithRx / LastReceiveAtMs
// 是原始证据，只放到 RPC 里供以后（或诊断）用，不参与 UI 判定。
type PeerStatus struct {
	Address         string `json:"address"`
	LatencyMs       int    `json:"latencyMs"` // -1 = core 没有测到
	Version         string `json:"version,omitempty"`
	Role            string `json:"role,omitempty"`
	Path            string `json:"path"`
	PathCount       int    `json:"pathCount"`
	PreferredPaths  int    `json:"preferredPaths,omitempty"`
	PathsWithRx     int    `json:"pathsWithRx,omitempty"`
	LastReceiveAtMs int64  `json:"lastReceiveAtMs,omitempty"`
	LastSendAtMs    int64  `json:"lastSendAtMs,omitempty"`

	// PathsOmitted > 0 表示 core 报告的 path 数超过 FLCLASHTIER_ZT_MAX_PATHS_PER_PEER，
	// 尾部没有导出（不允许静默丢弃）。
	PathsOmitted int `json:"pathsOmitted,omitempty"`

	// Paths 是逐 path 原始证据（9.1 导出）。字段直接从 ZT_PeerPhysicalPath 拷贝，
	// 不做任何判定：
	//   - lastSendAtMs 会被真实发送和 14 s 心跳/reprobe 定时器共同推进，
	//     不能当作“这个 path 发过数据帧”的证据；
	//   - lastReceiveAtMs 只在 hop==0（直连）包上刷新，中继帧不会更新它；
	//   - expired 恒为 0（Node::peers() 只拷贝通过 Path::valid() 的 path）；
	//   - txAgeMs / rxAgeMs 在对应时间戳为 0 时为 -1（“从未”），不是 0。
	Paths []PathStatus `json:"paths,omitempty"`
}

// PathStatus 是单条物理路径的原始快照（身份见文档：socketGen + localSocket + addr）。
type PathStatus struct {
	Addr            string `json:"addr"`
	Port            uint16 `json:"port"`
	Family          int    `json:"family"` // 4 / 6 / 0(unknown)
	Scope           int    `json:"scope"`
	Preferred       bool   `json:"preferred"`
	LocalSocket     uint64 `json:"localSocket"`
	LocalPort       uint32 `json:"localPort"`
	LastSendAtMs    int64  `json:"lastSendAtMs"`
	LastReceiveAtMs int64  `json:"lastReceiveAtMs"`
	TxAgeMs         int64  `json:"txAgeMs"`
	RxAgeMs         int64  `json:"rxAgeMs"`
}

// ---------------------------------------------------------------------------
// Last fatal start error
//
// 生命周期规则（2026-11-18 评审要求写清楚）：
//
//	来源：只来自 StartEngine 的失败（bind / node / join 等）
//	时机：StartEngine 返回错误时写入
//	清除：StartEngine 成功、以及 Stop 完成时清空
//
// 用包级变量而不是 Engine 字段：启动失败的 Engine 会被 abort 丢弃，
// 但 UI 仍需要在“没有引擎”的状态下看到失败原因。
// ---------------------------------------------------------------------------
var (
	startErrMu sync.Mutex
	startErr   string
	startErrAt time.Time
)

func recordStartError(err error) {
	if err == nil {
		return
	}
	startErrMu.Lock()
	startErr = err.Error()
	startErrAt = time.Now()
	startErrMu.Unlock()
}

func clearStartError() {
	startErrMu.Lock()
	startErr = ""
	startErrAt = time.Time{}
	startErrMu.Unlock()
}

func currentStartError() (string, int64) {
	startErrMu.Lock()
	defer startErrMu.Unlock()
	if startErr == "" {
		return "", 0
	}
	return startErr, startErrAt.UnixMilli()
}

// ---------------------------------------------------------------------------
// Small formatters shared by the status paths (pure, testable without cgo).
// ---------------------------------------------------------------------------

func formatPeerVersion(major, minor, rev int) string {
	if major < 0 {
		return ""
	}
	return fmt.Sprintf("%d.%d.%d", major, minor, rev)
}

func peerRoleString(role int32) string {
	switch role {
	case 0:
		return "LEAF"
	case 1:
		return "MOON"
	case 2:
		return "PLANET"
	}
	return ""
}
