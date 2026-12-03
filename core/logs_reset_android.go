//go:build android && cgo

package main

import "core/tun"

// resetDataPathLog 由 method.go 的 resetLogs 调用（#79）。
// 单独放 android 文件：core/tun 全部文件都是 android && cgo 约束，
// 直接 import 会让 Linux/desktop 构建拿不到包。
func resetDataPathLog() {
	tun.ResetDataPathLog()
}
