package logincident

import (
	"fmt"
	"path/filepath"
	"time"
)

// SegmentName 是故障段证据的文件名：<date>-<runID>-<id>.log。
//
// 命名集中在这里，不让接线处各自拼 —— 拼错一个分隔符，事后就会变成
// “段证据找不到”，而这类错误在日志系统里最难发现。
func SegmentName(t time.Time, runID uint16, id uint32) string {
	return fmt.Sprintf("%s-%03d-%03d.log", t.Format("2006-01-02"), runID, id)
}

// SegmentPath 是 SegmentName 的带目录版本（目录一般是 <home>/logs/incidents）。
func SegmentPath(dir string, t time.Time, runID uint16, id uint32) string {
	return filepath.Join(dir, SegmentName(t, runID, id))
}
