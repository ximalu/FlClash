//go:build android && cgo

package tun

// 数据面日志文件：把每 10 秒一行（变化时）的 [ZT] datapath 摘要同时写进
// <app home>/logs/zt-datapath.log，供 App 内一键导出。
//
// 只在「计数有变化」时写，正常使用量很小（10 s 一格）；但换网窗口内是 1 s
// 一格（switchWindow=300 s），一晚 56 次换网 ≈ 1.7 万行。因此滚动上限取
// 8 MiB + 一个 .1 历史档，覆盖约 11 小时：否则 5 h 夜跑只有最后 ~3 小时可查
// （2026-12-01 实测：2 MiB 时导出只有 04:18–06:59）。

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"

	"core/zerotier"

	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/log"
)

const (
	// 24 MiB：按实测 1.04 MiB/h（2026-12-03，8 MiB 只够 7.7 h）约覆盖 23 h，
	// 加上 .1 兜底可到 ~46 h。正常有「导出成功后清空」（#79），文件通常只有几 MiB；
	// 这个上限只负责「很久没导出」时不丢历史。
	dpLogMaxBytes = 24 << 20
	dpLogKeep     = 1 // 保留 1 个历史档（.1）
)

var (
	dpLogMu   sync.Mutex
	dpLogFile *os.File
	dpLogSize int64
	dpLogPath string
)

// DataPathLogPath 返回当前数据面日志文件路径（未初始化时为空）。
func DataPathLogPath() string {
	dpLogMu.Lock()
	defer dpLogMu.Unlock()
	return dpLogPath
}

func dpLogDir() string {
	dir := filepath.Join(constant.Path.HomeDir(), "logs")
	_ = os.MkdirAll(dir, 0o755)
	return dir
}

// dpLogWrite 追加一行到日志文件（必要时滚动）。失败仅静默降级，绝不影响数据面。
func dpLogWrite(line string) {
	dpLogMu.Lock()
	defer dpLogMu.Unlock()

	if dpLogFile == nil {
		dpLogPath = filepath.Join(dpLogDir(), "zt-datapath.log")
		f, err := os.OpenFile(dpLogPath, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0o644)
		if err != nil {
			dpLogPath = ""
			return
		}
		dpLogFile = f
		if st, err := f.Stat(); err == nil {
			dpLogSize = st.Size()
		}
	}

	entry := fmt.Sprintf("%s %s\n", time.Now().Format("2006-01-02 15:04:05"), line)
	n, err := dpLogFile.WriteString(entry)
	if err != nil {
		return
	}
	dpLogSize += int64(n)

	if dpLogSize > dpLogMaxBytes {
		_ = dpLogFile.Close()
		dpLogFile = nil
		dpLogSize = 0
		// 滚动：删除最旧的，把当前改为 .1
		if dpLogKeep > 0 {
			old := fmt.Sprintf("%s.%d", dpLogPath, dpLogKeep)
			_ = os.Remove(old)
			_ = os.Rename(dpLogPath, old)
		}
	}
}

// ResetDataPathLog 截断数据面日志及其历史档（导出成功后由 App 调用，#79）。
// 只做文件级清空，不动任何运行态计数：后续行继续使用绝对计数，分析侧按 delta 处理。
func ResetDataPathLog() bool {
	dpLogMu.Lock()
	defer dpLogMu.Unlock()
	if dpLogPath == "" {
		dpLogPath = filepath.Join(dpLogDir(), "zt-datapath.log")
	}
	if dpLogFile != nil {
		_ = dpLogFile.Close()
		dpLogFile = nil
	}
	_ = os.Truncate(dpLogPath, 0)
	_ = os.Remove(fmt.Sprintf("%s.%d", dpLogPath, dpLogKeep))
	dpLogSize = 0
	return true
}

// ResetAppDiagLog 清空 app-diag.log（Kotlin 侧 zt-bind 快照）与其 .1 归档（#82）。
//
// Kotlin 每次写入都是 appendText（写完即关），所以直接 truncate 不会打断写入端。
func ResetAppDiagLog() bool {
	dir := dpLogDir()
	ok := true
	if err := os.Truncate(filepath.Join(dir, "app-diag.log"), 0); err != nil && !os.IsNotExist(err) {
		ok = false
	}
	_ = os.Remove(filepath.Join(dir, "app-diag.log.1"))
	return ok
}

// logDataPathf 写到 App 日志流（日志页可见）和新管线。
//
// 2026-12-12：旧滚动文件（logs/zt-datapath.log）停止写入 —— 新日志库只认
// 新格式（logs/live/zt-datapath-*.log）。升级前导出的旧日志由研究侧保存，
// 不再从 App 内读取或兼容。
func logDataPathf(format string, args ...any) {
	line := fmt.Sprintf(format, args...)
	log.Infoln("%s", line)
	// 管线行由它自己补时间戳与 [ZT] 标签，这里把已有的前缀去掉。
	if msg := strings.TrimPrefix(line, "[ZT] "); msg != line {
		zerotier.EmitDatapath(msg)
	} else {
		zerotier.EmitDatapath(line)
	}
}
