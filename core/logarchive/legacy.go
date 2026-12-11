package logarchive

// 旧格式滚动文件的当日切片。
//
// 背景：新日志管线（logpipe → logs/live/<stream>-<YYYYMMDD>-<0|1>.log）目前只有
// zt-events 接了写入端；另外三条流仍写在 logs/ 下的旧滚动文件里：
//
//	logs/zt-datapath.log (+ .1)  24 MiB 滚动，行首 UTC "2006-01-02 15:04:05"
//	logs/zt-diag.log     (+ .1)   2 MiB 滚动，行首 JSON，t 字段带时区偏移
//	logs/app-diag.log    (+ .1)   2 MiB 滚动，同上
//
// 日包只读 live 时，这三类证据永远进不了归档（实测日包 15–68 KB，96% 是
// [ZT-INC]）。本文件让它在「该流当天没有 live 数据」时回退读旧文件，按日切片。
//
// 接线完成后该流会有 live 数据，回退自动失效 —— 不需要开关，也不会重复。

import (
	"bufio"
	"io"
	"os"
	"path/filepath"
	"strings"
	"time"
)

// legacyFile 描述一条流的旧格式文件。
type legacyFile struct {
	stream string
	base   string // 文件名（不含历史档后缀）
	json   bool   // 行首为 JSON（t 字段可直接解析成绝对时间）
}

var legacyFiles = []legacyFile{
	{stream: "zt-datapath", base: "zt-datapath.log"},
	{stream: "zt-diag", base: "zt-diag.log", json: true},
	{stream: "app-diag", base: "app-diag.log", json: true},
}

// legacyUnsupported 返回该流是否有旧文件可回退。
// zt-events 故意不在表里：live 已覆盖事件流，回退只会制造重复行。
func legacyFor(stream string) (legacyFile, bool) {
	for _, lf := range legacyFiles {
		if lf.stream == stream {
			return lf, true
		}
	}
	return legacyFile{}, false
}

// logsDir 从 LiveDir 推回 <home>/logs（Layout 里没有单独的 logs 目录字段）。
func logsDir(l Layout) string {
	return filepath.Dir(l.LiveDir)
}

// legacySegments 返回某条流在 [dayStart, dayEnd) 内可用的旧文件切片。
// 覆盖不到这一天（含文件已不存在、为空、被截断到更晚）时返回 nil。
func legacySegments(l Layout, stream string, dayStart, dayEnd time.Time) ([]Segment, error) {
	lf, ok := legacyFor(stream)
	if !ok {
		return nil, nil
	}
	dir := logsDir(l)
	// 历史档在前（更旧），当前文件在后，保证包内顺序与时间顺序一致。
	paths := []string{
		filepath.Join(dir, lf.base+".1"),
		filepath.Join(dir, lf.base),
	}
	var out []Segment
	for _, p := range paths {
		st, err := os.Stat(p)
		if err != nil {
			if os.IsNotExist(err) {
				continue
			}
			return nil, err
		}
		if !st.Mode().IsRegular() || st.Size() == 0 {
			continue
		}
		ok, err := legacyCovers(p, lf.json, dayStart, dayEnd)
		if err != nil {
			return nil, err
		}
		if !ok {
			continue
		}
		out = append(out, Segment{
			Stream: stream,
			Path:   p,
			Bytes:  st.Size(),
			Legacy: true,
			From:   dayStart,
			To:     dayEnd,
		})
	}
	return out, nil
}

// legacyCovers 用首行/末行时间判断旧文件是否与这一天相交。
// 只读头尾，避免为 7 个候选日反复整文件扫描（最大 24 MiB）。
func legacyCovers(path string, isJSON bool, dayStart, dayEnd time.Time) (bool, error) {
	f, err := os.Open(path)
	if err != nil {
		return false, err
	}
	defer f.Close()

	st, err := f.Stat()
	if err != nil {
		return false, err
	}
	size := st.Size()
	if size <= 0 {
		return false, nil
	}

	// 首行
	r := bufio.NewReaderSize(io.LimitReader(f, 64<<10), 8<<10)
	firstLine, _ := r.ReadString('\n')
	first, okFirst := legacyLineTime(firstLine, isJSON)

	// 末 8 KiB 找最后一个可解析时间戳
	const tailN = 8 << 10
	off := size - tailN
	if off < 0 {
		off = 0
	}
	buf := make([]byte, size-off)
	if _, err := f.ReadAt(buf, off); err != nil && err != io.EOF {
		return false, err
	}
	last, okLast := time.Time{}, false
	for _, ln := range strings.Split(string(buf), "\n") {
		if t, ok := legacyLineTime(ln, isJSON); ok {
			last, okLast = t, true
		}
	}

	if !okFirst && !okLast {
		return false, nil
	}
	if !okFirst {
		first = last
	}
	if !okLast {
		last = first
	}
	// 无序文件（被截断/改时钟）用保守判定：只要任一端落在当天内就算相交。
	if first.After(last) {
		return !(first.Before(dayStart) || first.After(dayEnd)) ||
			!(last.Before(dayStart) || last.After(dayEnd)), nil
	}
	return !(last.Before(dayStart) || first.After(dayEnd)), nil
}

// legacyLineTime 解析一行的时间戳，统一成绝对时间。
//
//	非 JSON：行首 "2006-01-02 15:04:05"，语义为 UTC（与现有 datapath 行一致）。
//	JSON   ：找 "t":"…" 里的 RFC3339（自带偏移，如 +08:00）。
func legacyLineTime(line string, isJSON bool) (time.Time, bool) {
	if isJSON {
		i := strings.Index(line, `"t":"`)
		if i < 0 {
			return time.Time{}, false
		}
		rest := line[i+5:]
		j := strings.IndexByte(rest, '"')
		if j <= 0 {
			return time.Time{}, false
		}
		t, err := time.Parse(time.RFC3339Nano, rest[:j])
		if err == nil {
			return t, true
		}
		// Go 侧 zt-diag 的 t 不带偏移（Android 上 Go 的 Local 就是 UTC），
		// 按 UTC 解析；Kotlin 侧 app-diag 带 +08:00，走上面的 RFC3339。
		for _, layout := range []string{"2006-01-02T15:04:05.000", "2006-01-02T15:04:05"} {
			if t2, err2 := time.ParseInLocation(layout, rest[:j], time.UTC); err2 == nil {
				return t2, true
			}
		}
		return time.Time{}, false
	}
	if len(line) < 19 {
		return time.Time{}, false
	}
	head := line[:19]
	if head[4] != '-' || head[7] != '-' || head[10] != ' ' || head[13] != ':' || head[16] != ':' {
		return time.Time{}, false
	}
	t, err := time.ParseInLocation("2006-01-02 15:04:05", head, time.UTC)
	if err != nil {
		return time.Time{}, false
	}
	return t, true
}

// scanLegacySegment 统计切片内的字节/行/首末时间（与 scanSegment 同口径，
// 只统计区间内的行；首末统一写成 UTC，便于与 live 段合并排序）。
func scanLegacySegment(s Segment) (segmentStat, error) {
	var st segmentStat
	err := eachLegacyLine(s, func(line string, ts time.Time) error {
		st.bytes += int64(len(line))
		st.lines++
		k := ts.UTC().Format("2006-01-02 15:04:05")
		if st.first == "" {
			st.first = k
		}
		st.last = k
		return nil
	})
	return st, err
}

// copyLegacySegment 把切片内的行原样写进日包（字节数必须与统计一致）。
func copyLegacySegment(w io.Writer, src io.Reader, s Segment) error {
	br := bufio.NewReaderSize(src, 64<<10)
	for {
		line, err := br.ReadString('\n')
		if len(line) > 0 {
			if t, ok := legacyLineTime(line, isJSONStream(s.Stream)); ok && inWindow(t, s) {
				if _, werr := io.WriteString(w, line); werr != nil {
					return werr
				}
			}
		}
		if err != nil {
			if err == io.EOF {
				return nil
			}
			return err
		}
	}
}

func eachLegacyLine(s Segment, fn func(line string, ts time.Time) error) error {
	f, err := os.Open(s.Path)
	if err != nil {
		return err
	}
	defer f.Close()
	br := bufio.NewReaderSize(f, 64<<10)
	isJSON := isJSONStream(s.Stream)
	for {
		line, err := br.ReadString('\n')
		if len(line) > 0 {
			if t, ok := legacyLineTime(line, isJSON); ok && inWindow(t, s) {
				if ferr := fn(line, t); ferr != nil {
					return ferr
				}
			}
		}
		if err != nil {
			if err == io.EOF {
				return nil
			}
			return err
		}
	}
}

func inWindow(t time.Time, s Segment) bool {
	if s.From.IsZero() {
		return true
	}
	return !t.Before(s.From) && t.Before(s.To)
}

func isJSONStream(stream string) bool {
	lf, ok := legacyFor(stream)
	return ok && lf.json
}
