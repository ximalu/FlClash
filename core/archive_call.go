package main

// archive_call.go —— 把 archive 包接到 core 的方法通道上（#95）。
//
// 分工：格式/上传/校验在 archive 包里（纯逻辑、Linux 可测）；
// 这里只做两件 android 侧才知道的事：
//   1. 把日志通道接到 zerotier 日志（落 zt-events.log）；
//   2. 远端校验通过之后，清零本机滚动日志（#79 / #82 的语义在这里执行）。
//
// 调用方：Dart 日志页按钮（manual）、Kotlin 广播接收器（broadcast）。

import (
	"os"
	"path/filepath"

	"core/archive"
	"core/zerotier"

	"github.com/metacubex/mihomo/constant"
)

func init() {
	archive.Logger = func(level, format string, args ...any) {
		if level == "warn" {
			zerotier.Warnf(format, args...)
			return
		}
		zerotier.Infof(format, args...)
	}
}

// wipeLogs 删除全部本地日志（隐私入口）：先关管线 → 删三个目录 → 清旧滚动存储。
func wipeLogs() zerotier.LogWipeResult {
	home := constant.Path.HomeDir()
	res := zerotier.WipeLogs(home)
	res.OldFiles = resetOldLogStore(home)
	return res
}

// resetOldLogStore 清旧滚动存储（truncate 当前文件 + 删 .1），返回清到的非空文件数。
// 这些文件各自有独立写端，不能交给 Dart 递归删除。
func resetOldLogStore(home string) int {
	n := 0
	for _, name := range []string{
		"zt-events.log", "zt-events.log.1",
		"zt-datapath.log", "zt-datapath.log.1",
		"zt-diag.log", "zt-diag.log.1",
		"app-diag.log", "app-diag.log.1",
	} {
		if st, err := os.Stat(filepath.Join(home, "logs", name)); err == nil && st.Size() > 0 {
			n++
		}
	}
	zerotier.ResetEventLog()
	resetDataPathLog()
	resetDiagLogs()
	return n
}

// ArchiveDaysParams 是自动归档的入参（只需版本信息，目录由 Go 自己算）。
type ArchiveDaysParams struct {
	AppVersion string `json:"appVersion"`
	Platform   string `json:"platform"`
}

// archiveDays 跑一次懒补做 + 保留清理。返回值只表达成败，细节进日志。
func archiveDays(params ArchiveDaysParams) bool {
	rep := zerotier.ArchiveDays(constant.Path.HomeDir(), params.AppVersion, params.Platform)
	return rep.Failed == ""
}

// ArchiveParams 是与 Dart / Kotlin 约定的入参（JSON）。
type ArchiveParams struct {
	Trigger     string `json:"trigger"`
	AppVersion  string `json:"appVersion"`
	Platform    string `json:"platform"`
	PackageName string `json:"packageName"`
}

func archiveLogs(params ArchiveParams) archive.Result {
	result := archive.Upload(archive.Params{
		HomeDir:     constant.Path.HomeDir(),
		Trigger:     params.Trigger,
		AppVersion:  params.AppVersion,
		Platform:    params.Platform,
		PackageName: params.PackageName,
	})
	if result.Ok {
		// 只有「远端确实存在且字节数一致」才允许清零（#79）。
		resetDataPathLog()
		zerotier.ResetEventLog()
		resetDiagLogs()
	}
	return result
}
