//go:build cgo

package zerotier

// 日志全量删除（隐私入口）。
//
// 为什么需要原生实现而不是在 Dart 里递归删：新分卷由 Go 侧的写端持有文件句柄，
// 删完文件后下一行写入会把它重建出来 —— 用户会看到「已删除」之后又出现一个小文件。
// 所以顺序是固定的：
//
//	1. 关闭日志管线（停止接收 → 排空 → 关文件），之后不会再写入 live
//	2. 清旧滚动存储（truncate + 删 .1）
//	3. 删 logs/live、logs/archive、logs/export
//
// 关闭后本次运行**不再记录日志**（不再重新打开管线）；重新连接 VPN（下一次
// engine start）时才会重新开始。UI 文案必须说明这一点，不能只说“已删除”。

import (
	"os"
	"path/filepath"
)

// LogWipeResult 是删除结果（UI 与日志共用一份结论）。
type LogWipeResult struct {
	PipeClosed   bool `json:"pipeClosed"`
	LiveFiles    int  `json:"liveFiles"`
	ArchiveFiles int  `json:"archiveFiles"`
	ExportFiles  int  `json:"exportFiles"`
	OldFiles     int  `json:"oldFiles"`
}

// wipeLogDirs 删除三个目录下的所有文件；返回各类文件数。目录本身保留。
func wipeLogDirs(home string) (live, archive, exported int) {
	logs := filepath.Join(home, "logs")
	live, _ = removeFiles(filepath.Join(logs, "live"))
	archive, _ = removeFiles(filepath.Join(logs, "archive"))
	exported, _ = removeFiles(filepath.Join(logs, "export"))
	return live, archive, exported
}

// removeFiles 删目录下的普通文件（不递归；这三个目录都是平铺的）。
func removeFiles(dir string) (int, error) {
	entries, err := os.ReadDir(dir)
	if err != nil {
		if os.IsNotExist(err) {
			return 0, nil
		}
		return 0, err
	}
	n := 0
	for _, e := range entries {
		if e.IsDir() {
			continue
		}
		if err := os.Remove(filepath.Join(dir, e.Name())); err == nil {
			n++
		}
	}
	return n, nil
}

// WipeLogs 关闭日志管线并删除三个日志目录（live / archive / export）。
// 旧滚动存储（zt-*.log）的清理由调用方（package main）负责 —— 那些写端不在
// 本包里，而且 android/非 android 的实现不同。
func WipeLogs(home string) LogWipeResult {
	res := LogWipeResult{}
	if home == "" {
		return res
	}

	// 1) 先管线：顺序不能反 —— 反了就会边删边写，删完又被重建。
	ztLogMu.Lock()
	hadPipe := ztLogPipe != nil
	ztLogMu.Unlock()
	if hadPipe {
		ztLogClose("wipe")
		res.PipeClosed = true
	}

	// 2) 三个目录。
	res.LiveFiles, res.ArchiveFiles, res.ExportFiles = wipeLogDirs(home)
	logf("info", "[LOG] wipe pipe=%v live=%d archive=%d export=%d",
		res.PipeClosed, res.LiveFiles, res.ArchiveFiles, res.ExportFiles)
	return res
}
