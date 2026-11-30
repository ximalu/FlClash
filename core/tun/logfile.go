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
	"sync"
	"time"

	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/log"
)

const (
	dpLogMaxBytes = 8 << 20 // 8 MiB（+ .1 历史档；1 s 换网采样下约覆盖 11 h）
	dpLogKeep     = 1       // 保留 1 个历史档（.1）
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

// logDataPathf 同时写到 App 日志流（日志页可见）和日志文件（可导出）。
func logDataPathf(format string, args ...any) {
	line := fmt.Sprintf(format, args...)
	log.Infoln("%s", line)
	dpLogWrite(line)
}
