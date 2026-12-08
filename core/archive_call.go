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
