package logarchive

import (
	"os"
	"time"
)

// DefaultMaxBackfill 是单次启动最多补做几个日包。
// 防止「一周没开机后连做七个 gzip」把一个本来就在启动阶段的进程拖慢。
const DefaultMaxBackfill = 3

// CatchUpReport 是懒补做 + 淘汰的完整结果（给 UI / 日志用）。
type CatchUpReport struct {
	Built      []Result
	Missing    []string
	Evicted    []Eviction
	LivePruned []string
}

// CatchUp 补做缺的日包，并顺带执行淘汰。返回补做了哪些、以及真正缺数据的日期。
//
// 为什么不用纯定时器：00:05 手机大概率在 Doze、进程可能不在；定时器只能保证
// 「有执行机会时做」，所以可靠路径是启动时懒补做。
func CatchUp(l Layout, now time.Time, h Header, maxBackfill int) (built []Result, missing []string, err error) {
	rep, err := CatchUpReportOf(l, now, h, maxBackfill)
	return rep.Built, rep.Missing, err
}

// CatchUpReportOf 是 CatchUp 的完整版本：额外返回被淘汰的日包与被清理的 live 分卷。
//
// 三条顺序约束（不能调）：
//  1. 先建包：没建成就不动任何旧东西；
//  2. 再淘汰 **按归档日期**（不用 mtime）；
//  3. 最后清 live，而且只清「已经有日包」的那些天 —— live 是归档输入，是证据，
//     不是缓存；归档失败时宁可占磁盘也不能删。
func CatchUpReportOf(l Layout, now time.Time, h Header, maxBackfill int) (CatchUpReport, error) {
	l = l.normalized()
	if maxBackfill <= 0 {
		maxBackfill = DefaultMaxBackfill
	}
	var rep CatchUpReport
	today := StartOfDay(now, l.loc())
	keep := l.keepDays()

	for d := 1; d <= keep; d++ {
		day := today.AddDate(0, 0, -d)
		if st, e := os.Stat(ArchivePath(l, day)); e == nil && st.Size() > 0 {
			continue
		}
		segs, _, e := DaySegmentsInWindow(l, day, day.AddDate(0, 0, 1))
		if e != nil {
			return rep, e
		}
		if len(segs) == 0 {
			// 当天没有任何分卷：可能是整天没开 VPN，也可能是被上一轮 PruneLive 删了。
			// 两种情况都只能如实报「缺」，不能当成「那天没事」。
			rep.Missing = append(rep.Missing, day.Format("2006-01-02"))
			continue
		}
		if len(rep.Built) >= maxBackfill {
			continue // 留给下一次启动
		}
		r, e := BuildDay(l, day, h, now, false)
		if e != nil {
			// 建包失败：直接返回，不淘汰任何东西（旧归档与旧分卷全部保留）。
			return rep, e
		}
		if r.Created {
			rep.Built = append(rep.Built, r)
		}
	}

	// 契约 v1 §5.3：时间不触发删除，容量是唯一原因；keepDays 只用于「缺哪几天」的判定。
	ev, e := PruneToBudget(l, l.maxBytes())
	if e != nil {
		return rep, e
	}
	rep.Evicted = ev

	pruned, e := PruneLive(l, now)
	if e != nil {
		return rep, e
	}
	rep.LivePruned = pruned
	return rep, nil
}

// Missing 只做查询：窗口内既没有日包、也没有 live 分卷的日期（升序）。
func Missing(l Layout, now time.Time) ([]string, error) {
	l = l.normalized()
	today := StartOfDay(now, l.loc())
	keep := l.keepDays()
	var out []string
	for d := 1; d <= keep; d++ {
		day := today.AddDate(0, 0, -d)
		if st, err := os.Stat(ArchivePath(l, day)); err == nil && st.Size() > 0 {
			continue
		}
		segs, _, err := DaySegmentsInWindow(l, day, day.AddDate(0, 0, 1))
		if err != nil {
			return nil, err
		}
		if len(segs) == 0 {
			out = append(out, day.Format("2006-01-02"))
		}
	}
	return out, nil
}
