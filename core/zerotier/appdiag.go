package zerotier

// Kotlin 侧系统/App 快照的写入适配器。
//
// 设计（kb: app-diag-adapter-design）：
//   管线可用 → 写 zt-diag 流（[APP] 标签），由日志库统一分卷/容量/导出；
//   管线未开 → 落备用文件 logs/app-diag.log（只覆盖 VPN 未启动的边界时刻）。
//
// 单一决策点在 Go：Kotlin 只产生记录，不自己决定落哪、也不自己管轮转。
// 运行中写入失败（队列满）**不回退**到备用文件 —— 那会把管线故障伪装成正常。

import (
	"os"
	"path/filepath"
	"strings"
	"sync"
)

const (
	appDiagFile    = "app-diag.log"
	appDiagMaxByte = int64(2) << 20
)

var appDiagMu sync.Mutex

// EmitAppDiag 写入一条 JSON 快照；返回是否进了新管线。
func EmitAppDiag(line []byte) bool {
	if len(line) == 0 {
		return false
	}
	if p := currentPipe(); p != nil {
		// 命中队列满时 Event 返回 false：只计数，不落备用文件。
		return p.Event(AppDiagStream(), "APP", "%s", string(line))
	}
	appendAppDiagFile(line)
	return false
}

// appendAppDiagFile 是备用路径：只在管线未初始化时使用。
func appendAppDiagFile(line []byte) {
	home := ztLogHome()
	if home == "" {
		return
	}
	dir := filepath.Join(home, "logs")
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return
	}
	path := filepath.Join(dir, appDiagFile)
	appDiagMu.Lock()
	defer appDiagMu.Unlock()
	if st, err := os.Stat(path); err == nil && st.Size() > appDiagMaxByte {
		_ = os.Remove(path + ".1")
		_ = os.Rename(path, path+".1")
	}
	f, err := os.OpenFile(path, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0o644)
	if err != nil {
		return
	}
	defer f.Close()
	body := strings.TrimRight(string(line), "\n")
	_, _ = f.WriteString(body + "\n")
}
