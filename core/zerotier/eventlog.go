//go:build cgo

package zerotier

// ZeroTier 事件日志文件（2026-11-27）。
//
// 为什么要单独落盘：ZT 事件原本寄居在 mihomo 的日志通道里 —— 那条通道同时受
// 「日志捕获记录」开关与 mihomo 日志等级过滤，内存缓冲还被业务连接日志挤占
// （实测 500 条只装得下 20–30 分钟，其余全被 [TCP]/[DNS] 顶掉）。而换网排障
// 最缺的恰恰是「几小时之前发生了什么」。
//
// 这里与 zt-datapath.log / zt-diag.log 同构：固定写入、自动滚动、保留一份历史档。
// 不受任何 UI 开关与日志等级影响 —— 证据不能被开关毁掉（设置项副标题已写明）。
// 量级：ZT 事件约 570 行/小时，4 MiB 约装 2.5 天，加 .1 共约 5 天。
//
// 行格式：2026-11-27 12:15:03Z [warn] [ZT] node restarted (...)
// 行首时间带显式时区偏移。Go 进程（Android）的 time.Local 就是 UTC，所以实际
// 看到的是 `…Z`；把偏移写进格式里，读日志的人不必再靠注释猜（#34）。

import (
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"
)

const (
	ztEventFileName = "zt-events.log"
	ztEventMaxBytes = 4 << 20 // 4 MiB 滚动，保留一份 .1

	// ztEventTimeLayout 行首时间：日期 + 时间 + 显式时区偏移。
	// UTC 下渲染成 `2026-11-27 12:15:03Z`，一眼能看出是 UTC 而不是本地时间。
	ztEventTimeLayout = "2006-01-02 15:04:05Z07:00"
)

var (
	ztEventMu   sync.Mutex
	ztEventFile *os.File
	ztEventSize int64
	ztEventPath string
	ztEventHome string
)

// ztEventSetHome 由 start() 调用：事件文件放在 App 私有目录的 logs/ 下。
func ztEventSetHome(home string) {
	ztEventMu.Lock()
	ztEventHome = home
	ztEventMu.Unlock()
}

// ZtEventLogPath 返回当前事件日志路径（未初始化时为空）。
func ZtEventLogPath() string {
	ztEventMu.Lock()
	defer ztEventMu.Unlock()
	return ztEventPath
}

// ztEventLine 渲染一行事件日志。抽成纯函数，测试才能用固定时间断言格式（#34）。
func ztEventLine(now time.Time, level, msg string) string {
	return now.Format(ztEventTimeLayout) + " [" + level + "] " + msg + "\n"
}

// NoteAppEvent 记录一条来自 Android 侧的系统状态事件（#53 观测面 A/B，2026-12-01）。
//
// 为什么由 App 自己记、而不靠宏回执/网络回执：换网实验的被测变量就是「对端是否可达」，
// 任何走网络的回执都会在链路坏的时候丢失（幸存者偏差）；本地事件不受影响，而且时间戳
// 与 [ZT-SWITCH] / rebind / datapath 同源（time.Now），可直接按时间对齐。
//
// 只做清洗（去换行、限长 200 B），空消息直接丢弃；绝不参与任何判定。
func NoteAppEvent(msg string) {
	msg = strings.ReplaceAll(msg, "\n", " ")
	msg = strings.ReplaceAll(msg, "\r", " ")
	msg = strings.TrimSpace(msg)
	if msg == "" {
		return
	}
	if len(msg) > 200 {
		msg = msg[:200]
	}
	// 新格式优先：系统状态事件进 zt-events 流（[SYS] 标签）。
	// 管线未打开（VPN 未运行）时退回旧文件，保证开机/待机这类早期事件不丢。
	if EmitEvent("SYS", "%s", msg) {
		return
	}
	ZtEventRecord("info", msg)
}

// ResetEventLog 截断事件日志及其历史档（导出成功后由 App 调用，#79）。
func ResetEventLog() bool {
	ztEventMu.Lock()
	defer ztEventMu.Unlock()
	if ztEventFile != nil {
		_ = ztEventFile.Close()
		ztEventFile = nil
	}
	if ztEventPath == "" && ztEventHome != "" {
		ztEventPath = filepath.Join(ztEventHome, "logs", ztEventFileName)
	}
	if ztEventPath != "" {
		_ = os.Truncate(ztEventPath, 0)
		_ = os.Remove(ztEventPath + ".1")
	}
	ztEventSize = 0
	return true
}

// ZtEventRecord 追加一行 ZT 事件。失败仅静默降级，绝不影响数据面。
func ZtEventRecord(level, msg string) {
	ztEventMu.Lock()
	defer ztEventMu.Unlock()
	if ztEventHome == "" {
		return
	}
	path := filepath.Join(ztEventHome, "logs", ztEventFileName)
	if ztEventFile == nil || ztEventPath != path {
		if ztEventFile != nil {
			_ = ztEventFile.Close()
			ztEventFile = nil
		}
		if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
			return
		}
		f, err := os.OpenFile(path, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0o644)
		if err != nil {
			return
		}
		if st, err := f.Stat(); err == nil {
			ztEventSize = st.Size()
		}
		ztEventFile, ztEventPath = f, path
	}
	line := ztEventLine(time.Now(), level, msg)
	if ztEventSize+int64(len(line)) > ztEventMaxBytes {
		_ = ztEventFile.Close()
		ztEventFile = nil
		_ = os.Rename(path, path+".1")
		f, err := os.OpenFile(path, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0o644)
		if err != nil {
			return
		}
		ztEventFile, ztEventSize = f, 0
	}
	if n, err := ztEventFile.WriteString(line); err == nil {
		ztEventSize += int64(n)
	}
}
