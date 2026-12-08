package logarchive

import (
	"os"
	"sync"
	"time"
)

// SegmentMaxBytes 是单个分卷的大小上限（规格 §6：每流 24 MiB）。
// 12 小时正常量级只有几 MB，这个闸门只防“故障风暴把单个文件撞大”。
const SegmentMaxBytes = int64(24) << 20

// FileSink 把已格式化的行写进 12 小时分卷，跨 12:00 自动换卷。
//
// 它实现 logring.Sink；写端在单个 goroutine 上被调用，但仍加锁 ——
// 因为 Close 可能来自另一个 goroutine（VPN 停止）。
//
// 两个分寸：
//  1. 换卷按**时间**（12:00 边界），不按大小；大小只做闸门，超了就滚到 `.1`。
//     `.1` 不会被 ScanLiveDays 当成当日分卷（文件名不再以 .log 结尾），
//     所以不会把昨天尾巴混进今天日包。
//  2. 写失败只计数并返回错，由 logring.Writer 计数与退避；本层不 panic、不阻塞。
type FileSink struct {
	layout   Layout
	stream   string
	maxBytes int64
	now      func() time.Time

	mu      sync.Mutex
	f       *os.File
	curPath string
	size    int64

	rollovers uint64
	writeErrs uint64
}

// NewFileSink 创建一个分卷写端；构造函数不建文件（首行写入时才创建）。
func NewFileSink(l Layout, stream string) *FileSink {
	if l.MaxBytes <= 0 {
		l.MaxBytes = DefaultMaxBytes
	}
	return &FileSink{layout: l.normalized(), stream: stream, maxBytes: SegmentMaxBytes, now: time.Now}
}

// WriteLine 写入一行（自动补行尾换行）；需要时先换卷。
func (s *FileSink) WriteLine(line []byte) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if len(line) == 0 {
		return nil
	}
	if err := s.ensureLocked(); err != nil {
		s.writeErrs++
		return err
	}
	if _, err := s.f.Write(line); err != nil {
		s.writeErrs++
		return err
	}
	s.size += int64(len(line))
	if line[len(line)-1] != '\n' {
		if _, err := s.f.Write([]byte{'\n'}); err != nil {
			s.writeErrs++
			return err
		}
		s.size++
	}
	return nil
}

// ensureLocked 保证当前有一个正确的文件句柄（首次写入或跨 12:00 时换卷）。
func (s *FileSink) ensureLocked() error {
	want := LivePath(s.layout, s.stream, s.now())
	if s.f != nil && s.curPath == want && s.size < s.maxBytes {
		return nil
	}
	if s.f != nil {
		// 大小闸门：先把这个文件改名成 .1，再开新文件（与旧 logfile 行为一致）。
		if s.size >= s.maxBytes {
			_ = s.f.Close()
			_ = os.Rename(s.curPath, s.curPath+".1")
		}
		s.f = nil
	}
	if err := os.MkdirAll(s.layout.LiveDir, 0o750); err != nil {
		return err
	}
	f, err := os.OpenFile(want, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0o640)
	if err != nil {
		return err
	}
	s.f = f
	s.curPath = want
	s.size = 0
	if st, err := f.Stat(); err == nil {
		s.size = st.Size()
	}
	s.rollovers++
	return nil
}

// Close 关闭当前句柄（可重复调用）。
func (s *FileSink) Close() error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.f == nil {
		return nil
	}
	err := s.f.Close()
	s.f = nil
	return err
}

// SinkStats 是写端自述（进诊断包 header / 排障用）。
type SinkStats struct {
	Path      string
	Size      int64
	Rollovers uint64
	WriteErrs uint64
}

// Stats 返回当前文件与计数。
func (s *FileSink) Stats() SinkStats {
	s.mu.Lock()
	defer s.mu.Unlock()
	return SinkStats{Path: s.curPath, Size: s.size, Rollovers: s.rollovers, WriteErrs: s.writeErrs}
}
