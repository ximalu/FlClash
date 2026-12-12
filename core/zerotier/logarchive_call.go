//go:build cgo

package zerotier

// 自动日归档的 Go 侧入口（正确性在这里，调度在 Dart）。
//
// 三条不变量（均已由 logarchive 的单测钉住）：
//  1. 归档哪一天由 **archiveDate**（自然日）决定，不由触发时刻决定 —— 00:05 只是
//     手动触发的时刻，不会把当天尚在写入的 live 提前封存；
//  2. 保留 7 天按**归档日期**算，不按 mtime；
//  3. 先建包成功（fsync + 回读校验 + rename），再清 live / 淘汰旧包；
//     任一步失败则分卷与旧归档全部保留。
//
// 幂等：已有日包的日期直接跳过，重复调用（启动懒补做 + 每小时巡检）不会重复压。

import (
	"path/filepath"
	"time"

	"core/logarchive"
	"core/logpipe"
)

// ArchiveReport 是归档进度的结构化结果（UI / 日志共用）。
type ArchiveReport struct {
	Built      []string `json:"built"`      // 本次新生成的日包
	Missing    []string `json:"missing"`    // 窗口内既无日包也无分卷的日期
	Evicted    []string `json:"evicted"`    // 被淘汰的日包（date:reason）
	LivePruned []string `json:"livePruned"` // 因已归档而清掉的 live 日期
	Failed     string   `json:"failed,omitempty"`
}

// ArchiveDays 跑一次「懒补做 + 保留清理」。home 为空时直接返回失败。
func ArchiveDays(home, appVersion, platform string) ArchiveReport {
	return archiveDaysAt(home, appVersion, platform, time.Now())
}

// archiveDaysAt 可注入时钟（测试用）。
func archiveDaysAt(home, appVersion, platform string, now time.Time) ArchiveReport {
	rep := ArchiveReport{}
	if home == "" {
		rep.Failed = "empty home"
		return rep
	}
	layout := logarchive.Layout{
		LiveDir:    filepath.Join(home, "logs", "live"),
		ArchiveDir: filepath.Join(home, "logs", "archive"),
		// Android 上 Go 的 Local 就是 UTC（见 eventlog.go）
		Location: time.UTC,
		// 与管线用同一个预算（设置页 9 档 → SetLogBudget）。
		MaxBytes: LogBudget(),
	}
	h := logarchive.Header{
		AppVersion:  appVersion,
		Platform:    platform,
		PackageName: "com.flclashtier",
		LogFormat:   3,
		Verbosity:   LogVerbosity(),
	}
	got, err := logarchive.CatchUpReportOf(layout, now, h, logarchive.DefaultMaxBackfill)
	for _, r := range got.Built {
		rep.Built = append(rep.Built, r.Day)
	}
	rep.Missing = got.Missing
	rep.LivePruned = got.LivePruned
	for _, e := range got.Evicted {
		rep.Evicted = append(rep.Evicted, e.Day+":"+e.Reason)
	}
	if err != nil {
		rep.Failed = err.Error()
		Warnf("[ARCH] auto archive failed: %v", err)
	}
	if p := currentPipe(); p != nil {
		p.Critical(logpipe.Events, "ZT-ARCH",
			"archive built=%d missing=%d evicted=%d livePruned=%d failed=%q",
			len(rep.Built), len(rep.Missing), len(rep.Evicted), len(rep.LivePruned), rep.Failed)
	}
	logf("info", "[ARCH] auto archive built=%d missing=%d evicted=%d livePruned=%d failed=%q",
		len(rep.Built), len(rep.Missing), len(rep.Evicted), len(rep.LivePruned), rep.Failed)
	return rep
}
