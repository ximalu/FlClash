package zerotier

/*
#include "wrapper.h"
*/
import "C"

import "time"

// 事件编号必须与 node/FlClashTierObs.hpp 的 enum 保持一致。
const (
	obsSAreport = 0
	obsSAadopt  = 1
	obsPushOut  = 2
	obsPushSkip = 3
	obsHelloOut = 4
	obsEchoOut  = 5
	obsCount    = 6
)

// obsPollInterval 决定事件时刻的分辨率。C 侧只在事件发生时写原子变量，
// 这里按秒取值：对一个跨度为 243 s 的问题，1 s 量化足够。
const obsPollInterval = time.Second

// obsSummaryInterval 是高频事件的汇总周期（ECHO/SA_REPORT 不能每条都写日志）。
const obsSummaryInterval = 60 * time.Second

type obsSnapshot struct {
	count uint64
	last  int64 // C 侧记录的时刻（Unix ms；0 = 从未发生）
}

func obsRead(i int) obsSnapshot {
	return obsSnapshot{
		count: uint64(C.flclashtier_zt_obs_count(C.int(i))),
		last:  int64(C.flclashtier_zt_obs_last_ms(C.int(i))),
	}
}

// obsLoop 把 C 侧计数器变成带时刻的日志行（只读观测，不改变任何行为）。
//
// 两类输出：
//   - 逐条：sa_adopt / push_out / hello_out —— 它们是分析时间线的锚点；
//   - 每 60 s 汇总：sa_report / echo_out / push_skip —— 证明“做了多少次但没成”。
//
// 注意：这些计数器只证明**本地把包交给了 socket**，不证明对端收到了。
// 对端侧的事实必须以 i3 的 peerwatch1s / t2cap 为准。
func (e *Engine) obsLoop() {
	defer e.wg.Done()

	prev := make([]obsSnapshot, obsCount)
	for i := 0; i < obsCount; i++ {
		prev[i] = obsRead(i)
	}
	lastSummary := time.Now()
	tick := time.NewTicker(obsPollInterval)
	defer tick.Stop()

	for {
		select {
		case <-e.stopCh:
			return
		case now := <-tick.C:
			for i := 0; i < obsCount; i++ {
				cur := obsRead(i)
				if cur.count == prev[i].count {
					continue
				}
				delta := cur.count - prev[i].count
				sincePrev := int64(-1)
				if prev[i].last > 0 && cur.last > prev[i].last {
					sincePrev = cur.last - prev[i].last
				}
				aux1 := int32(C.flclashtier_zt_obs_aux1(C.int(i)))
				aux2 := int32(C.flclashtier_zt_obs_aux2(C.int(i)))
				switch i {
				case obsSAadopt:
					Infof("[ZT-EVT] sa_adopt n=%d at=%d scope=%d (self surface CHANGED; upstream resets lr on this path)",
						delta, cur.last, aux1)
				case obsPushOut:
					Infof("[ZT-PUSH] sent n=%d at=%d hops=%d eps=%d since_last=%dms (this is what teaches peers our endpoint)",
						delta, cur.last, aux1, aux2, sincePrev)
				case obsHelloOut:
					Infof("[ZT-HELLO] sent n=%d at=%d since_last=%dms", delta, cur.last, sincePrev)
				}
				prev[i] = cur
			}

			if now.Sub(lastSummary) >= obsSummaryInterval {
				lastSummary = now
				sr := prev[obsSAreport]
				eo := prev[obsEchoOut]
				ps := prev[obsPushSkip]
				if sr.count > 0 || eo.count > 0 || ps.count > 0 {
					Infof("[ZT-EVT] totals sa_report=%d echo_out=%d push_skip=%d (cumulative; echo 14s/peer, push throttled)",
						sr.count, eo.count, ps.count)
				}
			}
		}
	}
}
