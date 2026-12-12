package zerotier

import "sync/atomic"

// 日志采集档位（2026-12-12，规格 D-40）：brief / detail。
//
// 这是**唯一**会改变“记什么”的设置（容量只影响删什么）。两档必须有可观测的
// 数据差异，否则就是假开关（导出的 header 写 detail 而正文与 brief 一模一样，
// 评审 P0-1 判失败）。差异定义：
//
//	brief   只记聚合事实：1 s 窗口的 sendto 失败汇总（fails/missed/top16）；
//	detail  额外记**逐条**失败事实（端点 + errno + 时刻），每窗口最多 20 条，
//	        超出计入 omitted —— “为什么失败”需要逐条，聚合只给“失败多少”。
//
// 档位只看管线打开那一刻（与容量预算同理）：热改要重开文件句柄，不值得
// 为一次设置去动正在写的日志；设置页文案必须写明“下次连接 VPN 生效”。
const (
	LogVerbosityBrief  = "brief"
	LogVerbosityDetail = "detail"
)

// 0 = 未设置（brief），1 = detail。用整数存字符串避免锁。
var logVerbosityDetail atomic.Bool

// SetLogVerbosity 写入档位并返回生效值（非法值退回 brief，不报错）。
func SetLogVerbosity(level string) string {
	if level == LogVerbosityDetail {
		logVerbosityDetail.Store(true)
		return LogVerbosityDetail
	}
	logVerbosityDetail.Store(false)
	return LogVerbosityBrief
}

// LogVerbosity 返回当前档位（未设置时 brief）。
func LogVerbosity() string {
	if logVerbosityDetail.Load() {
		return LogVerbosityDetail
	}
	return LogVerbosityBrief
}

// LogDetailEnabled 是给热路径用的速查。
func LogDetailEnabled() bool { return logVerbosityDetail.Load() }
