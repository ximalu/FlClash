//go:build !android || !cgo

package main

// resetDataPathLog 在非 Android 构建里是 no-op（#79）。
func resetDataPathLog() {}

// resetDiagLogs 在非 Android 构建里是 no-op（#82）。
func resetDiagLogs() {}
