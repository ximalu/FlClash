package zerotier

import (
	"encoding/json"
	"net/netip"
	"sort"
	"sync/atomic"
	"time"
)

// D4：per-peer 业务帧计数（adapter 出口处的 snat / 入口处的 dnat）。
//
// 为什么需要：全局 snat/dnat 只能回答「有没有业务」，回答不了「谁在说话」。
// 换网时「i3 的帧停了但 30U 还在动」与「两边一起停」是两条完全不同的结论，
// 而这两种以前只能靠抓包区分。
//
// 身份用 ZT 分配 IP：ZT 的 L2 本地拿不到「MAC → node address」映射（那需要
// controller 的成员表），IP 是本地唯一能可靠对齐的身份。所以 `addr` 是
// 对端的 ZT 内网 IP，不是 node address。
const (
	// peerFrameTopN 是每窗输出的对端数（按活动量降序）。
	peerFrameTopN = 8
	// peerFrameMaxPeers 是表上限：超出的新对端不再建条目（只累加 dropped），
	// 防止异常网络把 map 无限拉长。
	peerFrameMaxPeers = 64
)

// peerFrameCounters 是单个对端的累计帧数（双向分开）。
type peerFrameCounters struct {
	tx atomic.Uint64 // TUN → ZT（我们发出去的）
	rx atomic.Uint64 // ZT → TUN（对端发来的）
}

// PeerFrameSample 是一个对端的累计计数快照（导出用）。
type PeerFrameSample struct {
	Addr string `json:"addr"`
	Tx   uint64 `json:"tx"`
	Rx   uint64 `json:"rx"`
}

// notePeer 给一个对端记一帧。热路径：先 Load（命中时零分配），只有新对端才建条目。
func (a *Adapter) notePeer(addr netip.Addr, tx bool) {
	if !addr.IsValid() {
		return
	}
	if v, ok := a.peerFrames.Load(addr); ok {
		c := v.(*peerFrameCounters)
		if tx {
			c.tx.Add(1)
		} else {
			c.rx.Add(1)
		}
		return
	}
	// 表满：不再建新条目，但计数不能静默丢 —— 记到 dropped 里由摘要带出。
	if a.peerFramesN.Load() >= peerFrameMaxPeers {
		a.peerFrameDropped.Add(1)
		return
	}
	c := &peerFrameCounters{}
	if tx {
		c.tx.Add(1)
	} else {
		c.rx.Add(1)
	}
	if _, loaded := a.peerFrames.LoadOrStore(addr, c); loaded {
		v, _ := a.peerFrames.Load(addr)
		cc := v.(*peerFrameCounters)
		if tx {
			cc.tx.Add(1)
		} else {
			cc.rx.Add(1)
		}
		return
	}
	a.peerFramesN.Add(1)
}

// PeerFrameTotals 返回全量对端的累计计数（按地址排序，导出与比对稳定）。
func (a *Adapter) PeerFrameTotals() []PeerFrameSample {
	out := make([]PeerFrameSample, 0, 8)
	a.peerFrames.Range(func(k, v any) bool {
		addr, ok := k.(netip.Addr)
		if !ok {
			return true
		}
		c := v.(*peerFrameCounters)
		out = append(out, PeerFrameSample{Addr: addr.String(), Tx: c.tx.Load(), Rx: c.rx.Load()})
		return true
	})
	sort.Slice(out, func(i, j int) bool { return out[i].Addr < out[j].Addr })
	return out
}

// PeerFrameDropped 返回因表满而没能归入对端的帧数（累计）。
func (a *Adapter) PeerFrameDropped() uint64 { return a.peerFrameDropped.Load() }

// PeerFrameDeltas 逐对端求差（cur - prev），只保留本窗有活动的条目。
//
// 新出现的对端按 cur 计；消失的对端不输出（它已经不在表里，差值无意义）。
func PeerFrameDeltas(prev, cur []PeerFrameSample) []PeerFrameSample {
	pm := make(map[string]PeerFrameSample, len(prev))
	for _, p := range prev {
		pm[p.Addr] = p
	}
	out := make([]PeerFrameSample, 0, len(cur))
	for _, c := range cur {
		p := pm[c.Addr]
		dtx, drx := c.Tx-p.Tx, c.Rx-p.Rx
		if dtx == 0 && drx == 0 {
			continue
		}
		out = append(out, PeerFrameSample{Addr: c.Addr, Tx: dtx, Rx: drx})
	}
	return out
}

// PeerFrameWindow 是一个 10 s 窗口的 D4 记录。
type PeerFrameWindow struct {
	WindowMs     int64             `json:"windowMs"`
	Peers        int               `json:"peers"`
	Tx           uint64            `json:"tx"`
	Rx           uint64            `json:"rx"`
	Top          []PeerFrameSample `json:"top"`
	PeersOmitted int               `json:"peersOmitted"`
	Dropped      uint64            `json:"dropped"`
}

// BuildPeerFrameWindow 聚合一窗：总数、top-N、省略数与表满丢弃数。
func BuildPeerFrameWindow(deltas []PeerFrameSample, window time.Duration, dropped uint64) PeerFrameWindow {
	w := PeerFrameWindow{WindowMs: window.Milliseconds(), Peers: len(deltas), Dropped: dropped}
	for _, d := range deltas {
		w.Tx += d.Tx
		w.Rx += d.Rx
	}
	sort.Slice(deltas, func(i, j int) bool {
		si, sj := deltas[i].Tx+deltas[i].Rx, deltas[j].Tx+deltas[j].Rx
		if si != sj {
			return si > sj
		}
		return deltas[i].Addr < deltas[j].Addr
	})
	if len(deltas) > peerFrameTopN {
		w.PeersOmitted = len(deltas) - peerFrameTopN
		deltas = deltas[:peerFrameTopN]
	}
	w.Top = deltas
	return w
}

// d4Record 是写进 zt-diag 的 D4 记录（信封 + 窗口平铺）。
type d4Record struct {
	T      string `json:"t"`
	Reason string `json:"reason"`
	D      int    `json:"d"`
	PeerFrameWindow
}

// JSON 组装一行 D4 记录（不带换行）。
func (w PeerFrameWindow) JSON(now time.Time, reason string) ([]byte, error) {
	return json.Marshal(d4Record{
		T:               now.UTC().Format("2006-01-02T15:04:05.000") + "Z",
		Reason:          reason,
		D:               4,
		PeerFrameWindow: w,
	})
}
