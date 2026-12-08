package logarchive

import (
	"os"
	"time"
)

// DefaultMaxBackfill 是单次启动最多补做几个日包。
// 防止「一周没开机后连做七个 gzip」把一个本来就在启动阶段的进程拖慢。
const DefaultMaxBackfill = 3

// CatchUp 补做缺的日包，并顺带执行淘汰。返回补做了哪些、以及真正缺数据的日期。
//
// 为什么不用纯定时器：00:05 手机大概率在 Doze、进程可能不在；定时器只能保证
// 「有执行机会时做」，所以可靠路径是启动时懒补做。
func CatchUp(l Layout, now time.Time, h Header, maxBackfill int) (built []Result, missing []string, err error) {
	l = l.normalized()
	if maxBackfill <= 0 {
		maxBackfill = DefaultMaxBackfill
	}
	today := StartOfDay(now, l.loc())
	keep := l.keepDays()

	for d := 1; d <= keep; d++ {
		day := today.AddDate(0, 0, -d)
		if st, e := os.Stat(ArchivePath(l, day)); e == nil && st.Size() > 0 {
			continue
		}
		segs, e := DaySegments(l, day)
		if e != nil {
			return built, missing, e
		}
		if len(segs) == 0 {
			// 当天没有任何分卷：可能是整天没开 VPN，也可能是被上一轮 PruneLive 删了。
			// 两种情况都只能如实报「缺」，不能当成「那天没事」。
			missing = append(missing, day.Format("2006-01-02"))
			continue
		}
		if len(built) >= maxBackfill {
			continue // 留给下一次启动
		}
		r, e := BuildDay(l, day, h, now, false)
		if e != nil {
			return built, missing, e
		}
		if r.Created {
			built = append(built, r)
		}
	}

	if _, e := Prune(l, now); e != nil {
		return built, missing, e
	}
	return built, missing, nil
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
		segs, err := DaySegments(l, day)
		if err != nil {
			return nil, err
		}
		if len(segs) == 0 {
			out = append(out, day.Format("2006-01-02"))
		}
	}
	return out, nil
}
