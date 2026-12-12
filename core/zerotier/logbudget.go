package zerotier

import (
	"path/filepath"
	"sync/atomic"

	"core/logarchive"
)

// 日志容量预算（2026-12-12，契约 v1 §5.3：容量是唯一会真删数据的原因）。
//
// 为什么预算存在这里而不是每个调用点一份：布局在两处构造（管线启动、日归档），
// 两处必须用同一个值 —— 否则「设置页说 128 MB」而管线按 64 MB 滚，永远对不上。
//
// 9 档对应 Dart 设置页的下拉选项，Go 侧不写死档位，只做区间钳制：
// 档位是 UI 的事，Go 只负责「别把预置弄成 1 KB 或 4 GB」。
const (
	// LogBudgetDefault 是未设置时的预算（与 logarchive.DefaultMaxBytes 一致）。
	LogBudgetDefault = int64(64) << 20
	// LogBudgetMin 是下限：低于这个值时一份诊断导出都放不下。
	LogBudgetMin = int64(8) << 20
	// LogBudgetMax 是上限：再大的日志对手机存储没有意义，只会掩盖配置错误。
	LogBudgetMax = int64(512) << 20
)

var logBudgetBytes atomic.Int64 // 0 = 未设置，用默认

// SetLogBudget 设置预算并返回生效值。0 或负数 = 恢复默认。
//
// 只改后续构造的 Layout；已经打开的管线要到下次启动 VPN 才生效 ——
// 热改预算就得重开文件句柄，不值得为一次设置动正在写的日志。
func SetLogBudget(bytes int64) int64 {
	switch {
	case bytes <= 0:
		logBudgetBytes.Store(0)
		return LogBudgetDefault
	case bytes < LogBudgetMin:
		logBudgetBytes.Store(LogBudgetMin)
		return LogBudgetMin
	case bytes > LogBudgetMax:
		logBudgetBytes.Store(LogBudgetMax)
		return LogBudgetMax
	}
	logBudgetBytes.Store(bytes)
	return bytes
}

// LogBudget 返回生效预算（未设置时为默认）。
func LogBudget() int64 {
	if v := logBudgetBytes.Load(); v > 0 {
		return v
	}
	return LogBudgetDefault
}

// LogStatsReport 是给设置页/状态行用的库占用快照。
type LogStatsReport struct {
	LiveBytes    int64  `json:"liveBytes"`
	ArchiveBytes int64  `json:"archiveBytes"`
	LimitBytes   int64  `json:"limitBytes"`
	Archives     int    `json:"archives"`
	OldestDay    string `json:"oldestDay,omitempty"`
	NewestDay    string `json:"newestDay,omitempty"`
	Exceeded     bool   `json:"exceeded"`
}

// LogStats 统计一次库占用（只读，不触发清理）。
//
// 覆盖天数 = 有日包的天数：live 只是当天/尚未归档的输入，把它算成「覆盖天数」
// 会让“昨天没归档”看起来像“昨天有数据”。
func LogStats(home string) LogStatsReport {
	rep := LogStatsReport{LimitBytes: LogBudget()}
	if home == "" {
		rep.Exceeded = false
		return rep
	}
	layout := logarchive.Layout{
		LiveDir:    filepath.Join(home, "logs", "live"),
		ArchiveDir: filepath.Join(home, "logs", "archive"),
		MaxBytes:   rep.LimitBytes,
	}
	live, archive, err := logarchive.Usage(layout)
	if err == nil {
		rep.LiveBytes, rep.ArchiveBytes = live, archive
	}
	if as, err := logarchive.ScanArchives(layout); err == nil {
		rep.Archives = len(as)
		if len(as) > 0 {
			rep.OldestDay = as[0].Day
			rep.NewestDay = as[len(as)-1].Day
		}
	}
	rep.Exceeded = rep.LiveBytes+rep.ArchiveBytes > rep.LimitBytes
	return rep
}
