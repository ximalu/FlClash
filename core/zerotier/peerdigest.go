package zerotier

import (
	"encoding/json"
	"fmt"
	"net"
	"sort"
	"strconv"
	"strings"
	"time"
)

// D2 紧凑对端摘要（10 s 一行）。
//
// 回答两个问题：
//  1. 对端的包还在不在进来 —— `rx=` 年龄推进 = 还在进来，冻结 = 没有入向包；
//  2. preferred 的那条物理路径现在指向哪个端点，它自己的收发年龄是多少。
//
// 为什么必须与 datapath 摘要分开：datapath 行「计数未变化则沉默」，而换网后的
// 典型形态恰恰是所有计数一起冻结 —— 那时最需要看的正是这里的年龄还在不在涨。
// 把它挂在计数变化上，等于在最需要它的时刻不输出。
//
// 本文件只做「快照 → 文本/JSON」的纯转换：不做判定、不触发探测、不改任何状态。
const (
	// peerDigestGap 是硬心跳间隔：内容完全不变也每 10 s 出一行。
	peerDigestGap = 10 * time.Second
	// peerDigestMinGap 是「内容变化」触发的最短间隔，防止一秒一行。
	peerDigestMinGap = time.Second
	// peerDigestMaxPaths 是每个 peer 最多导出的物理路径条数（当前只导出 preferred 那条）。
	peerDigestMaxPaths = 1
)

// PeerDigestPath 是一条物理路径的摘要（只保留端点与年龄，不做 direct/relay 判定）。
type PeerDigestPath struct {
	Addr   string
	Port   uint16
	Family int
	RxS    int64 // 距最后一次收到该 path 的包多少秒；-1 = 从未收到
	TxS    int64 // 距最后一次在该 path 上发包多少秒；-1 = 从未发过
}

// Endpoint 返回 host:port 形式（IPv6 带方括号）。
func (p PeerDigestPath) Endpoint() string {
	return net.JoinHostPort(p.Addr, strconv.Itoa(int(p.Port)))
}

// PeerDigestPeer 是一个 LEAF 对端在当前时刻的摘要。
type PeerDigestPeer struct {
	Address string
	Paths   int // core 报告的物理路径总数
	Pref    int // 其中 preferred 的条数
	RxS     int64

	// PrefPath 是 preferred 的那条路径。core 报告 Pref>0 但路径明细里找不到
	// preferred 标记时（明细被 FLCLASHTIER_ZT_MAX_PATHS_PER_PEER 截断）为 nil。
	PrefPath *PeerDigestPath
	// Omitted 是 core 报告了、但本记录没有导出的路径条数（不允许静默丢弃）。
	Omitted int
}

// PeerDigest 是一次采集的结果。Known=false 表示没有活的 node 或查询失败，
// 那是「未知」，不是「0 个对端」。
type PeerDigest struct {
	Known bool
	Peers []PeerDigestPeer
}

// BuildPeerDigest 把一次 PeerSnapshot 转成摘要（纯函数）。
//
// 只保留 LEAF：GLOBE / moon / supernode 的对端表与「我们的业务对端还说不说话」
// 无关，混进来只会挤占行预算、稀释判读。
func BuildPeerDigest(snap PeerSnapshot, nowMs int64) PeerDigest {
	if !snap.Known {
		return PeerDigest{}
	}
	d := PeerDigest{Known: true}
	for _, p := range snap.Peers {
		if p.Role != "LEAF" {
			continue
		}
		item := PeerDigestPeer{
			Address: p.Address,
			Paths:   p.PathCount,
			Pref:    p.PreferredPaths,
			RxS:     ageSeconds(nowMs, p.LastReceiveAtMs),
		}
		item.PrefPath = pickPreferredPath(p.Paths, nowMs)
		exported := 0
		if item.PrefPath != nil {
			exported = 1
		}
		if item.Paths > exported {
			item.Omitted = item.Paths - exported
		}
		d.Peers = append(d.Peers, item)
	}
	// 排序：core 的对端顺序不保证稳定，顺序抖动会让「内容是否变化」每拍都成立。
	sort.Slice(d.Peers, func(i, j int) bool { return d.Peers[i].Address < d.Peers[j].Address })
	return d
}

// pickPreferredPath 从路径明细里挑 preferred 那条。
//
// 多条都标 preferred 时取收包最新的那条（RxS 最小，-1 视为最旧），再按发送年龄、
// 端点字典序兜底 —— 只为结果稳定，不代表「更优路径」的判断。
func pickPreferredPath(paths []PathStatus, nowMs int64) *PeerDigestPath {
	var best *PeerDigestPath
	for _, p := range paths {
		if !p.Preferred {
			continue
		}
		cand := &PeerDigestPath{
			Addr:   p.Addr,
			Port:   p.Port,
			Family: p.Family,
			RxS:    ageSeconds(nowMs, p.LastReceiveAtMs),
			TxS:    ageSeconds(nowMs, p.LastSendAtMs),
		}
		if best == nil || lessPath(cand, best) {
			best = cand
		}
	}
	return best
}

func lessPath(a, b *PeerDigestPath) bool {
	if a.RxS != b.RxS {
		if a.RxS < 0 {
			return false
		}
		if b.RxS < 0 {
			return true
		}
		return a.RxS < b.RxS
	}
	if a.TxS != b.TxS {
		if a.TxS < 0 {
			return false
		}
		if b.TxS < 0 {
			return true
		}
		return a.TxS < b.TxS
	}
	if a.Addr != b.Addr {
		return a.Addr < b.Addr
	}
	return a.Port < b.Port
}

// ageSeconds 把绝对毫秒时间戳换成「多少秒前」；<=0 表示从未发生，返回 -1。
// 时钟回拨导致的负差值按 0 处理：年龄是证据，不能出现负值。
func ageSeconds(nowMs, atMs int64) int64 {
	if atMs <= 0 {
		return -1
	}
	d := (nowMs - atMs) / 1000
	if d < 0 {
		return 0
	}
	return d
}

// Text 是写进 zt-datapath 的紧凑正文（datapath 行尾 peerRx 段同源）。
func (d PeerDigest) Text() string {
	if !d.Known {
		return "unknown"
	}
	if len(d.Peers) == 0 {
		return "noleaf"
	}
	parts := make([]string, 0, len(d.Peers))
	for _, p := range d.Peers {
		parts = append(parts, p.Text())
	}
	return strings.Join(parts, ",")
}

// Text 是单个 peer 的正文：addr(paths=N,pref=M,rx=…s[,prefAddr=…,prefRx=…s,prefTx=…s])。
// pref>0 但明细里没有 preferred 路径时写 `prefAddr=-` —— 明确「core 说有、但明细没给」，
// 不写成空值让人误读成「没有 preferred」。
func (p PeerDigestPeer) Text() string {
	var b strings.Builder
	fmt.Fprintf(&b, "%s(paths=%d,pref=%d,rx=%ds", p.Address, p.Paths, p.Pref, p.RxS)
	if p.PrefPath != nil {
		fmt.Fprintf(&b, ",prefAddr=%s,prefRx=%ds,prefTx=%ds",
			p.PrefPath.Endpoint(), p.PrefPath.RxS, p.PrefPath.TxS)
	} else if p.Pref > 0 {
		b.WriteString(",prefAddr=-")
	}
	b.WriteString(")")
	return b.String()
}

// Signature 是与时间无关的结构指纹：端点/路径数/preferred 数/是否拿到 preferred 明细。
//
// 只用来判断「结构变了没有」。年龄每秒都在变，若拿 Text 做比较，变化触发会退化成
// 一秒一行 —— 那正是 10 s 节奏要避免的。
func (d PeerDigest) Signature() string {
	if !d.Known {
		return "unknown"
	}
	parts := make([]string, 0, len(d.Peers))
	for _, p := range d.Peers {
		var b strings.Builder
		fmt.Fprintf(&b, "%s|%d|%d", p.Address, p.Paths, p.Pref)
		if p.PrefPath != nil {
			fmt.Fprintf(&b, "|%s|%d|%d", p.PrefPath.Addr, p.PrefPath.Port, p.PrefPath.Family)
		} else {
			b.WriteString("|-")
		}
		parts = append(parts, b.String())
	}
	return strings.Join(parts, ",")
}

// d2Record / d2Peer / d2Path 是写进 zt-diag 的 D2 记录形状（契约 §8：D 记录统一进 zt-diag）。
// 键名一旦发布就是消费端契约，改语义要升 format（见 CONTRACT.md §8）。
type d2Record struct {
	T      string   `json:"t"`
	Reason string   `json:"reason"`
	D      int      `json:"d"`
	Known  bool     `json:"known"`
	Peers  []d2Peer `json:"peers"`
}

type d2Peer struct {
	Addr        string  `json:"addr"`
	Paths       int     `json:"paths"`
	Pref        int     `json:"pref"`
	RxS         int64   `json:"rxS"`
	PrefPath    *d2Path `json:"prefPath,omitempty"`
	PrefMissing bool    `json:"prefPathMissing,omitempty"`
	Omitted     int     `json:"pathsOmitted,omitempty"`
}

type d2Path struct {
	Addr   string `json:"addr"`
	Port   uint16 `json:"port"`
	Family int    `json:"fam"`
	RxS    int64  `json:"rxS"`
	TxS    int64  `json:"txS"`
}

// JSON 组装一行 D2 记录（不带换行；管线负责补行首时间与 [ZT-DIAG] 标签）。
func (d PeerDigest) JSON(now time.Time, reason string) ([]byte, error) {
	rec := d2Record{
		T:      now.UTC().Format("2006-01-02T15:04:05.000") + "Z",
		Reason: reason,
		D:      2,
		Known:  d.Known,
		Peers:  make([]d2Peer, 0, len(d.Peers)),
	}
	for _, p := range d.Peers {
		row := d2Peer{Addr: p.Address, Paths: p.Paths, Pref: p.Pref, RxS: p.RxS, Omitted: p.Omitted}
		if p.PrefPath != nil {
			row.PrefPath = &d2Path{
				Addr:   p.PrefPath.Addr,
				Port:   p.PrefPath.Port,
				Family: p.PrefPath.Family,
				RxS:    p.PrefPath.RxS,
				TxS:    p.PrefPath.TxS,
			}
		} else if p.Pref > 0 {
			row.PrefMissing = true
		}
		rec.Peers = append(rec.Peers, row)
	}
	return json.Marshal(rec)
}

// PeerDigestGate 决定这一拍要不要输出 D2 记录：
//   - 首次立即输出；
//   - 结构变化（Signature 变了）≥1 s 后输出；
//   - 其余情况每 10 s 一个硬心跳。
//
// 不做成定时器：调用方已经在 1 s 的 tick 里，多一个 goroutine 只会多一处竞态。
type PeerDigestGate struct {
	lastAt  time.Time
	lastSig string
	ever    bool
}

// Should 报告本次是否输出；返回 true 时内部状态已推进到本次。
func (g *PeerDigestGate) Should(now time.Time, sig string) bool {
	if !g.ever {
		g.ever, g.lastAt, g.lastSig = true, now, sig
		return true
	}
	elapsed := now.Sub(g.lastAt)
	if elapsed < peerDigestMinGap {
		return false
	}
	if elapsed >= peerDigestGap || sig != g.lastSig {
		g.lastAt, g.lastSig = now, sig
		return true
	}
	return false
}
