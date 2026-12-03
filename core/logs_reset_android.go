//go:build android && cgo

package main

import (
	"core/tun"
	"core/zerotier"
)

// resetDataPathLog 由 method.go 的 resetLogs 调用（#79）。
// 单独放 android 文件：core/tun 全部文件都是 android && cgo 约束，
// 直接 import 会让 Linux/desktop 构建拿不到包。
func resetDataPathLog() {
	tun.ResetDataPathLog()
}

// resetDiagLogs 清空诊断快照（zt-diag + app-diag，#82）。
// 它们原先不在清空范围里：内容已在导出包中，但每次导出都会被整份重新打包。
func resetDiagLogs() {
	zerotier.ResetDiagLog()
	tun.ResetAppDiagLog()
}
