package zerotier

import (
	"encoding/json"
	"net"
	"sort"
	"strconv"
	"time"
)

// D1：sendto 硬失败逐条聚合（1 s 一行 JSON）。
//
// 原来的事实链只把每条失败喂给 incident 状态机与内存小环（SENDERR），**不落盘**：
// 事后只能看到「wire tx err 合计涨了」，看不到「哪个端点、哪类 errno、什么节奏」。
// 换网后的典型问句恰恰是这两个：同一端点连续 ENETUNREACH = 这条路径死了；
// 多个端点同时 EHOSTUNREACH = 上层路由没了。
//
// 为什么聚合而不是逐条落盘：一次故障可以一秒几百条，逐条写会把日志撑爆，
// 而且判读要的正是「每秒每个端点多少次」这种密度信息。
// 为什么 1 s 限流：与 datapath 同源节奏，不额外唤醒；窗口内没失败就一行不写。
const (
	sendFailWindowMs = int64(1000)
	sendFailTopN     = 16
)

// sendFailKey 是聚合键：一个端点 + 一类 errno。
type sendFailKey struct {
	Endp  string
	Fam   int
	Errno int
}

// SendFailErrnoCount 是一类 errno 在窗口内的条数。
type SendFailErrnoCount struct {
	Errno int    `json:"errno"`
	Name  string `json:"name"`
	N     int    `json:"n"`
}

// SendFailEndpoint 是一个（端点, errno）组合在窗口内的条数。
type SendFailEndpoint struct {
	EP    string `json:"ep"`
	Fam   int    `json:"fam"`
	Errno int    `json:"errno"`
	N     int    `json:"n"`
}

// SendFailSummary 是一个 1 s 窗口的 D1 记录。
type SendFailSummary struct {
	WindowMs         int64                `json:"windowMs"`
	Fails            int                  `json:"fails"`
	Missed           uint64               `json:"missed"`
	ByErrno          []SendFailErrnoCount `json:"byErrno"`
	Top              []SendFailEndpoint   `json:"top"`
	EndpointsOmitted int                  `json:"endpointsOmitted"`
}

// Empty 报告这个窗口有没有需要写的东西（没失败就不落盘）。
func (s SendFailSummary) Empty() bool { return s.Fails == 0 && s.Missed == 0 }

// SendFailAgg 是窗口累加器。非并发安全：只在管线的单 goroutine 里用。
type SendFailAgg struct {
	counts  map[sendFailKey]int
	errnos  map[int]int
	endps   map[string]struct{}
	total   int
	missed  uint64
	lastAt  time.Time
	started bool
}

// Add 收一条 sendto 失败事实。
func (a *SendFailAgg) Add(f sendErrFact) {
	if a.counts == nil {
		a.counts = make(map[sendFailKey]int)
		a.errnos = make(map[int]int)
		a.endps = make(map[string]struct{})
	}
	ep := net.JoinHostPort(f.Addr, strconv.Itoa(int(f.Port)))
	a.counts[sendFailKey{Endp: ep, Fam: int(f.Family), Errno: int(f.Errno)}]++
	a.errnos[int(f.Errno)]++
	a.endps[ep] = struct{}{}
	a.total++
}

// AddMissed 累加「环被覆盖而丢掉」的条数（不静默丢）。
func (a *SendFailAgg) AddMissed(n uint64) { a.missed += n }

// Flush 到点就结算一个窗口：距上次结算不足 1 s、或窗口内什么也没有时返回 ok=false。
func (a *SendFailAgg) Flush(now time.Time) (SendFailSummary, bool) {
	if !a.started {
		a.started, a.lastAt = true, now
		return SendFailSummary{}, false
	}
	if now.Sub(a.lastAt) < time.Duration(sendFailWindowMs)*time.Millisecond {
		return SendFailSummary{}, false
	}
	s := SendFailSummary{
		WindowMs: now.Sub(a.lastAt).Milliseconds(),
		Fails:    a.total,
		Missed:   a.missed,
	}
	a.lastAt = now
	if s.Empty() {
		return s, false
	}
	for errno, n := range a.errnos {
		s.ByErrno = append(s.ByErrno, SendFailErrnoCount{Errno: errno, Name: errnoName(errno), N: n})
	}
	sort.Slice(s.ByErrno, func(i, j int) bool {
		if s.ByErrno[i].N != s.ByErrno[j].N {
			return s.ByErrno[i].N > s.ByErrno[j].N
		}
		return s.ByErrno[i].Errno < s.ByErrno[j].Errno
	})
	keys := make([]sendFailKey, 0, len(a.counts))
	for k := range a.counts {
		keys = append(keys, k)
	}
	sort.Slice(keys, func(i, j int) bool {
		ci, cj := a.counts[keys[i]], a.counts[keys[j]]
		if ci != cj {
			return ci > cj
		}
		if keys[i].Endp != keys[j].Endp {
			return keys[i].Endp < keys[j].Endp
		}
		return keys[i].Errno < keys[j].Errno
	})
	for i, k := range keys {
		if i >= sendFailTopN {
			break
		}
		s.Top = append(s.Top, SendFailEndpoint{EP: k.Endp, Fam: k.Fam, Errno: k.Errno, N: a.counts[k]})
	}
	// 超限必须显式计数（不能静默丢）。D1 的单位是端点，不是 path。
	exported := make(map[string]struct{}, len(s.Top))
	for _, e := range s.Top {
		exported[e.EP] = struct{}{}
	}
	for ep := range a.endps {
		if _, ok := exported[ep]; !ok {
			s.EndpointsOmitted++
		}
	}
	// 结算后清空窗口（只保留节奏）。
	a.counts = nil
	a.errnos = nil
	a.endps = nil
	a.total = 0
	a.missed = 0
	return s, true
}

// d1Record 是写进 zt-diag 的 D1 记录：信封 + 窗口摘要平铺（不是嵌套 data）。
type d1Record struct {
	T      string `json:"t"`
	Reason string `json:"reason"`
	D      int    `json:"d"`
	SendFailSummary
}

// JSON 组装一行 D1 记录（不带换行；管线补行首时间与 [ZT-DIAG] 标签）。
func (s SendFailSummary) JSON(now time.Time, reason string) ([]byte, error) {
	return json.Marshal(d1Record{
		T:               now.UTC().Format("2006-01-02T15:04:05.000") + "Z",
		Reason:          reason,
		D:               1,
		SendFailSummary: s,
	})
}
