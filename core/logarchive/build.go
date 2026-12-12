package logarchive

import (
	"bufio"
	"compress/gzip"
	"fmt"
	"io"
	"os"
	"strings"
	"time"
)

// Result 是一次建日包的结果。
type Result struct {
	Day      string // 2006-01-02
	Created  bool
	Skipped  bool // 已存在且非 force
	NoData   bool // 当天没有任何 live 分卷（≠ 故障，可能整天没开 VPN）
	Bytes    int64
	Lines    int64
	Coverage [2]string // 首个 / 末个时间戳（可读）
}

// segmentStat 是扫描一遍分卷得到的统计。
type segmentStat struct {
	bytes int64
	lines int64
	first string
	last  string
	min   string // 全部可信时间戳的字典序最小者（字符串定宽 ISO，可直接比）
	max   string
}

// BuildDay 把某天的两个 12h 分卷组装成一个日包。
//
// 顺序（缺一步都不算原子，规格 §10）：写 .tmp → gzip 收尾 → fsync → close
// → 回读解压比对字节数/行数 → rename → 同步父目录。任一步失败只删 .tmp，
// 旧日包保持不动。
func BuildDay(l Layout, day time.Time, h Header, now time.Time, force bool) (Result, error) {
	l = l.normalized()
	d := StartOfDay(day, l.loc())
	dayStr := d.Format("2006-01-02")
	final := ArchivePath(l, d)

	if st, err := os.Stat(final); err == nil && st.Size() > 0 && !force {
		return Result{Day: dayStr, Skipped: true, Bytes: st.Size()}, nil
	}

	segs, unverified, err := DaySegmentsInWindow(l, d, d.AddDate(0, 0, 1))
	if err != nil {
		return Result{}, err
	}
	if len(segs) == 0 {
		return Result{Day: dayStr, NoData: true}, nil
	}

	// 第一遍：统计。header 需要「每流字节数 / 覆盖区间」，而 gzip 是流式写入，
	// 不能写了再回头填，所以先扫一遍。这一天量级 ~10-30 MB，00:05 跑一次可接受。
	var totalLines int64
	var cov [2]string
	stats := make([]segmentStat, len(segs))
	for i, s := range segs {
		st, err := scanSegment(s.Path)
		if err != nil {
			return Result{}, err
		}
		stats[i] = st
		totalLines += st.lines
		mergeCoverage(&cov, st.first, st.last)
	}

	if err := os.MkdirAll(l.ArchiveDir, 0o750); err != nil {
		return Result{}, err
	}

	// 第二遍：流式写入 .tmp。
	var hdr strings.Builder
	h.writeLines(&hdr, now, dayStr, segs, cov, unverified)
	extBytes := int64(len(hdr.String()))
	extLines := int64(strings.Count(hdr.String(), "\n"))

	tmp := final + ".tmp"
	f, err := os.Create(tmp)
	if err != nil {
		return Result{}, err
	}
	cleanup := func() { _ = f.Close(); _ = os.Remove(tmp) }

	zw := gzip.NewWriter(f)
	if _, err := io.WriteString(zw, hdr.String()); err != nil {
		cleanup()
		return Result{}, err
	}
	for i, s := range segs {
		prefix := fmt.Sprintf("\n\n===== %s.log =====\n", s.Stream)
		if _, err := io.WriteString(zw, prefix); err != nil {
			cleanup()
			return Result{}, err
		}
		extBytes += int64(len(prefix)) + stats[i].bytes
		extLines += int64(strings.Count(prefix, "\n")) + stats[i].lines

		src, err := os.Open(s.Path)
		if err != nil {
			cleanup()
			return Result{}, err
		}
		if _, err := io.Copy(zw, src); err != nil {
			_ = src.Close()
			cleanup()
			return Result{}, err
		}
		_ = src.Close()
	}
	if err := zw.Close(); err != nil {
		cleanup()
		return Result{}, err
	}
	if err := f.Sync(); err != nil {
		cleanup()
		return Result{}, err
	}
	if err := f.Close(); err != nil {
		_ = os.Remove(tmp)
		return Result{}, err
	}

	// 回读校验：解压一遍，比对字节数与行数。gzip 自带 CRC，解压能读完就说明 CRC 也对。
	if err := verifyGzip(tmp, extBytes, extLines); err != nil {
		_ = os.Remove(tmp)
		return Result{}, fmt.Errorf("archive verify failed: %w", err)
	}

	if err := os.Rename(tmp, final); err != nil {
		_ = os.Remove(tmp)
		return Result{}, err
	}
	syncDir(l.ArchiveDir)

	st, _ := os.Stat(final)
	var size int64
	if st != nil {
		size = st.Size()
	}
	return Result{Day: dayStr, Created: true, Bytes: size, Lines: totalLines, Coverage: cov}, nil
}

// scanSegment 扫一遍分卷：字节数、行数、首/末时间戳。
func scanSegment(path string) (segmentStat, error) {
	f, err := os.Open(path)
	if err != nil {
		return segmentStat{}, err
	}
	defer f.Close()

	var st segmentStat
	r := bufio.NewReaderSize(f, 64<<10)
	for {
		line, err := r.ReadString('\n')
		if len(line) > 0 {
			st.bytes += int64(len(line))
			st.lines++
			if ts, ok := lineTS(line); ok {
				if st.first == "" {
					st.first = ts
				}
				st.last = ts
				// 覆盖区间用 min/max，而不是 first/last：时钟回拨时 first 可能
				// 大于 last，拿它判窗口会漏卷（审计意见）。
				if st.min == "" || ts < st.min {
					st.min = ts
				}
				if ts > st.max {
					st.max = ts
				}
			}
		}
		if err != nil {
			if err == io.EOF {
				break
			}
			return segmentStat{}, err
		}
	}
	return st, nil
}

// lineTS 抽取行首时间戳（支持 "2006-01-02 15:04:05" 与 "2006-01-02T15:04:05"）。
// 取不到就跳过 —— 覆盖区间只用于写进 header，不作为判定依据。
func lineTS(line string) (string, bool) {
	if len(line) < 19 {
		return "", false
	}
	head := line[:19]
	if head[4] != '-' || head[7] != '-' {
		return "", false
	}
	if head[10] != ' ' && head[10] != 'T' {
		return "", false
	}
	if head[13] != ':' || head[16] != ':' {
		return "", false
	}
	return head, true
}

func mergeCoverage(cov *[2]string, first, last string) {
	if first != "" && (cov[0] == "" || first < cov[0]) {
		cov[0] = first
	}
	if last != "" && (cov[1] == "" || last > cov[1]) {
		cov[1] = last
	}
}

// verifyGzip 解压一遍并比对字节数 / 行数。
func verifyGzip(path string, wantBytes, wantLines int64) error {
	f, err := os.Open(path)
	if err != nil {
		return err
	}
	defer f.Close()
	zr, err := gzip.NewReader(f)
	if err != nil {
		return err
	}
	defer zr.Close()

	var gotBytes, gotLines int64
	buf := make([]byte, 64<<10)
	for {
		n, err := zr.Read(buf)
		if n > 0 {
			gotBytes += int64(n)
			gotLines += int64(countNL(buf[:n]))
		}
		if err != nil {
			if err == io.EOF {
				break
			}
			return err
		}
	}
	if gotBytes != wantBytes || gotLines != wantLines {
		return fmt.Errorf("content mismatch: bytes %d/%d lines %d/%d", gotBytes, wantBytes, gotLines, wantLines)
	}
	return nil
}

func countNL(b []byte) int {
	n := 0
	for _, c := range b {
		if c == '\n' {
			n++
		}
	}
	return n
}

// syncDir 同步目录项（部分平台不支持，失败忽略）。
func syncDir(dir string) {
	d, err := os.Open(dir)
	if err != nil {
		return
	}
	_ = d.Sync()
	_ = d.Close()
}
