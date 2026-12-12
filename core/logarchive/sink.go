package logarchive

import (
	"bytes"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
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

	// 本卷自述：每卷关闭（换卷或停止）时写一行 [SEG]，让「缺行/异常结束」
	// 可以机械判断，而不是靠文件大小猜。
	lines int64
	first string
	last  string
	qmin  uint64
	qmax  uint64

	// 会话级统计（[SEG] 一行 = 一次写入会话）。
	// runID=管线 RunID；offset=打开时已有字节；sbytes=本会话写入字节。
	runID  uint16
	offset int64
	sbytes int64
}

// NewFileSink 创建一个分卷写端；构造函数不建文件（首行写入时才创建）。
func NewFileSink(l Layout, stream string) *FileSink {
	return NewFileSinkAt(l, stream, nil)
}

// NewFileSinkAt 同上，但分卷命名用注入的时钟。
//
// 为什么必须能注入：行内时间戳与文件名里的日期如果来自两个时钟，就会出现
// 「行首写着 12-08、文件名却是 20261209」这种最难发现的分歧（2026-12-09 被
// logpipe 的端到端用例当场揭穿）。调用方应把同一个时钟同时给行前缀与命名。
func NewFileSinkAt(l Layout, stream string, now func() time.Time) *FileSink {
	return NewFileSinkAtRun(l, stream, now, 0)
}

// NewFileSinkAtRun 同上，并记录管线 RunID（写进 [SEG] 的 run=）。
// 非管线构造（测试/工具）传 0。
func NewFileSinkAtRun(l Layout, stream string, now func() time.Time, runID uint16) *FileSink {
	if l.MaxBytes <= 0 {
		l.MaxBytes = DefaultMaxBytes
	}
	s := &FileSink{layout: l.normalized(), stream: stream, maxBytes: SegmentMaxBytes, now: time.Now, runID: runID}
	if now != nil {
		s.now = now
	}
	return s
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
	s.sbytes += int64(len(line))
	if line[len(line)-1] != '\n' {
		if _, err := s.f.Write([]byte{'\n'}); err != nil {
			s.writeErrs++
			return err
		}
		s.size++
		s.sbytes++
	}
	s.noteLineLocked(line)
	return nil
}

// noteLineLocked 记录本卷的首末时间与行号范围（只读行首与尾部，零分配）。
func (s *FileSink) noteLineLocked(line []byte) {
	if len(line) < 20 || line[4] != '-' || line[10] != ' ' {
		return
	}
	ts := string(line[:19])
	if s.first == "" {
		s.first = ts
	}
	s.last = ts
	s.lines++
	// q= 在 meta 尾部：只扫最后 96 字节，避免整行扫描。
	tail := line
	if len(tail) > 96 {
		tail = tail[len(tail)-96:]
	}
	if i := bytes.Index(tail, []byte(" q=")); i >= 0 {
		j := i + 3
		k := j
		for k < len(tail) && tail[k] >= '0' && tail[k] <= '9' {
			k++
		}
		if v, err := strconv.ParseUint(string(tail[j:k]), 10, 64); err == nil {
			if s.qmin == 0 || v < s.qmin {
				s.qmin = v
			}
			if v > s.qmax {
				s.qmax = v
			}
		}
	}
}

// writeFooterLocked 在关闭当前卷之前写一行自述。失败只计错，不阻塞。
func (s *FileSink) writeFooterLocked(reason string) {
	if s.f == nil || s.lines == 0 {
		return
	}
	line := fmt.Sprintf("[SEG] stream=%s file=%s run=%d offset=%d sbytes=%d bytes=%d lines=%d first=%s last=%s q=%d..%d closed=%s\n",
		s.stream, filepath.Base(s.curPath), s.runID, s.offset, s.sbytes, s.size,
		s.lines, s.first, s.last, s.qmin, s.qmax, reason)
	if _, err := s.f.WriteString(line); err != nil {
		s.writeErrs++
	}
	s.lines, s.first, s.last, s.qmin, s.qmax = 0, "", "", 0, 0
	s.sbytes = 0
}

// ensureLocked 保证当前有一个正确的文件句柄（首次写入或跨 12:00 时换卷）。
func (s *FileSink) ensureLocked() error {
	want := LivePath(s.layout, s.stream, s.now())
	if s.f != nil && s.curPath == want && s.size < s.maxBytes {
		return nil
	}
	if s.f != nil {
		// 换卷前先写本卷自述，再关闭（跨 12:00 与大小闸门两条路径共用）。
		s.writeFooterLocked("rotate")
		_ = s.f.Close()
		// 大小闸门：把这个文件改名成 .1（与旧 logfile 行为一致）。
		if s.size >= s.maxBytes {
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
	s.offset = s.size // 打开已有文件：会话字节区间从这里开始
	s.sbytes = 0
	s.lines, s.first, s.last, s.qmin, s.qmax = 0, "", "", 0, 0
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
	s.writeFooterLocked("close")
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
