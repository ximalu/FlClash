// Package logarchive 负责日志的磁盘侧：12 小时分卷的命名与扫描、按天组装 gzip
// 日包（fsync → 回读校验 → 原子 rename）、7 天保留与容量兜底、以及启动时的懒补做。
//
// 为什么单独成包：纯逻辑（只碰文件与 gzip），不依赖 android / cgo / mihomo /
// zerotier，Linux 上 go test 秒级可验。与 core/archive 的分工：
//   - core/archive：「交出去」（导出包 + WebDAV 上传 + 回读校验）；
//   - core/logarchive：「留下来」（实时分卷 + 日包 + 保留）。
//
// 两条刻意的设计（规格 v3 §10）：
//  1. 日包只在封卷后一次性生成，不做 multi-member gzip 追加 —— 追加中途被杀会留下
//     「完整旧 member + 残缺新 member」，不同解压器行为还不一致。
//  2. 建日包时不删当天 live 分卷：上传要读「最近 12 小时」，跨零点时仍需要前一天
//     的分卷。live 的删除统一由 PruneLive 按「该日期次日 12:00 + 1 小时余量」执行。
package logarchive

import (
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

// 默认参数（规格 §10）。
const (
	DefaultKeepDays = 7
	DefaultMaxBytes = int64(64) << 20 // 64 MiB

	// liveKeepAfterDayEnd：某天的 live 分卷在该天结束后还保留多久。
	// 理由：上传只取「最近 12 小时」，零点后的前 12 小时仍可能引用前一天的分卷。
	// 12:00 之后窗口不再跨天，给 1 小时余量避免边界抖动。
	liveKeepAfterDayEnd = 13 * time.Hour

	archiveHeaderStart = "===== FlClashTier log export ====="
	archiveHeaderEnd   = "===== end of header ====="
)

// Layout 是磁盘布局与保留策略。
type Layout struct {
	LiveDir    string   // <home>/logs/live
	ArchiveDir string   // <home>/logs/archive
	Streams    []string // 基名，顺序决定日包 body 的段顺序，如 zt-events / zt-datapath
	KeepDays   int
	MaxBytes   int64
	Location   *time.Location // 日切与时区；nil = time.Local
}

func (l Layout) loc() *time.Location {
	if l.Location == nil {
		return time.Local
	}
	return l.Location
}

func (l Layout) keepDays() int {
	if l.KeepDays <= 0 {
		return DefaultKeepDays
	}
	return l.KeepDays
}

func (l Layout) maxBytes() int64 {
	if l.MaxBytes <= 0 {
		return DefaultMaxBytes
	}
	return l.MaxBytes
}

// normalized 填默认流顺序（与导出 header 的 aux 顺序一致）。
func (l Layout) normalized() Layout {
	if len(l.Streams) == 0 {
		l.Streams = []string{"zt-events", "zt-datapath", "zt-diag", "app-diag"}
	}
	return l
}

// half 返回 12 小时分卷编号：0 = 00:00–11:59，1 = 12:00–23:59。
func half(t time.Time) int {
	if t.Hour() < 12 {
		return 0
	}
	return 1
}

// StartOfDay 返回某天本地零点。
func StartOfDay(t time.Time, loc *time.Location) time.Time {
	if loc == nil {
		loc = time.Local
	}
	y, m, d := t.In(loc).Date()
	return time.Date(y, m, d, 0, 0, 0, 0, loc)
}

// LivePath 返回某流在 t 时刻所属的分卷路径。
func LivePath(l Layout, stream string, t time.Time) string {
	lt := t.In(l.loc())
	return filepath.Join(l.LiveDir, fmt.Sprintf("%s-%s-%d.log", stream, lt.Format("20060102"), half(lt)))
}

// ArchivePath 返回某天的日包路径。
func ArchivePath(l Layout, day time.Time) string {
	return filepath.Join(l.ArchiveDir, StartOfDay(day, l.loc()).Format("2006-01-02")+".log.gz")
}

// Segment 是一个已存在的 live 分卷。
type Segment struct {
	Stream string
	Path   string
	Bytes  int64
}

// DaySegments 返回某天存在的所有 live 分卷（按 Streams 顺序、再按 0/1 次序）。
func DaySegments(l Layout, day time.Time) ([]Segment, error) {
	l = l.normalized()
	base := StartOfDay(day, l.loc())
	var out []Segment
	for _, stream := range l.Streams {
		for h := 0; h < 2; h++ {
			t := base.Add(time.Duration(h) * 12 * time.Hour)
			p := LivePath(l, stream, t)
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
			out = append(out, Segment{Stream: stream, Path: p, Bytes: st.Size()})
		}
	}
	return out, nil
}

// parseUTCStamp 解析正文行首时间戳（UTC）。
func parseUTCStamp(s string) (time.Time, bool) {
	t, err := time.Parse("2006-01-02 15:04:05", s)
	if err != nil {
		return time.Time{}, false
	}
	return t.UTC(), true
}

// streamOfLiveName 从分卷名取 stream，并校验它属于本布局。
func streamOfLiveName(name string, l Layout) (string, bool) {
	base := strings.TrimSuffix(name, ".log")
	if base == name {
		return "", false
	}
	i := strings.LastIndex(base, "-")
	if i <= 0 {
		return "", false
	}
	half := base[i+1:]
	if half != "0" && half != "1" {
		return "", false
	}
	rest := base[:i]
	j := strings.LastIndex(rest, "-")
	if j <= 0 || len(rest[j+1:]) != 8 {
		return "", false
	}
	stream := rest[:j]
	for _, s := range l.Streams {
		if string(s) == stream {
			return stream, true
		}
	}
	return "", false
}

// DaySegmentsInWindow 返回正文覆盖与 [from,to) 相交的 live 分卷。
//
// 三态规则（Dart `intersects` 与这里必须一致）：
//  1. 有可信 UTC 时间戳 → 用 min..max 判交集；
//  2. 非空但无任何可信时间戳 → 保守纳入，并返回名字到 unverified 名单；
//  3. 空文件 → 不纳入（无内容）。
//
// 不看文件名：文件名只是“创建时本地墙钟”的标签，改时区后不可靠。
func DaySegmentsInWindow(l Layout, from, to time.Time) ([]Segment, []string, error) {
	l = l.normalized()
	entries, err := os.ReadDir(l.LiveDir)
	if err != nil {
		if os.IsNotExist(err) {
			return nil, nil, nil
		}
		return nil, nil, err
	}
	var out []Segment
	var unverified []string
	for _, e := range entries {
		name := e.Name()
		stream, ok := streamOfLiveName(name, l)
		if !ok {
			continue
		}
		path := filepath.Join(l.LiveDir, name)
		st, err := scanSegment(path)
		if err != nil {
			return nil, nil, err
		}
		if st.bytes == 0 {
			continue
		}
		seg := Segment{Stream: stream, Path: path, Bytes: st.bytes}
		if st.min == "" {
			unverified = append(unverified, name)
			out = append(out, seg)
			continue
		}
		mn, ok1 := parseUTCStamp(st.min)
		mx, ok2 := parseUTCStamp(st.max)
		if !ok1 || !ok2 {
			unverified = append(unverified, name)
			out = append(out, seg)
			continue
		}
		if mn.Before(to) && mx.Add(time.Second).After(from) {
			out = append(out, seg)
		}
	}
	order := make(map[string]int, len(l.Streams))
	for i, s := range l.Streams {
		order[string(s)] = i
	}
	// 保持「流顺序 → 卷名」的稳定次序：日包正文靠这个次序与 header 对得上。
	sort.Slice(out, func(i, j int) bool {
		if order[out[i].Stream] != order[out[j].Stream] {
			return order[out[i].Stream] < order[out[j].Stream]
		}
		return out[i].Path < out[j].Path
	})
	sort.Strings(unverified)
	return out, unverified, nil
}

// ArchiveInfo 是一个已存在的日包。
type ArchiveInfo struct {
	Day   string // 2006-01-02
	Path  string
	Bytes int64
}

// ScanArchives 列出归档目录里所有日包，按键名升序。
func ScanArchives(l Layout) ([]ArchiveInfo, error) {
	entries, err := os.ReadDir(l.ArchiveDir)
	if err != nil {
		if os.IsNotExist(err) {
			return nil, nil
		}
		return nil, err
	}
	var out []ArchiveInfo
	for _, e := range entries {
		name := e.Name()
		if !strings.HasSuffix(name, ".log.gz") {
			continue
		}
		info, err := e.Info()
		if err != nil {
			continue
		}
		out = append(out, ArchiveInfo{Day: strings.TrimSuffix(name, ".log.gz"), Path: filepath.Join(l.ArchiveDir, name), Bytes: info.Size()})
	}
	sort.Slice(out, func(i, j int) bool { return out[i].Day < out[j].Day })
	return out, nil
}

// Header 是日包开头的自描述信息（规格 §5 里磁盘侧能提供的那些）。
// 取件端 sniff_kind 依赖 archiveHeaderStart + PackageName 两行，不能省。
type Header struct {
	AppVersion     string
	BuildID        string
	PackageName    string
	Platform       string
	LogFormat      int
	Verbosity      string
	DetailSinceMs  int64
	RunID          uint16
	BootID         string
	RingCapacity   int
	RingUsed       int
	RingOldestMs   int64
	RingDropped    uint64
	LogDropped     uint64
	CritDropped    uint64
	CritOverflowMs int64
}

// writeLines 把 header 写成与导出包同形的 key: value 行，并以 end-of-header 收尾。
// exportedAt / scope / archiveDate / coverage / aux* 依赖当天数据，由组装处传入。
func (h Header) writeLines(b *strings.Builder, exportedAt time.Time, day string, aux []Segment, coverage [2]string, unverified []string) {
	fmt.Fprintln(b, archiveHeaderStart)
	fmt.Fprintf(b, "appVersion: %s\n", orDash(h.AppVersion))
	fmt.Fprintf(b, "buildId: %s\n", orDash(h.BuildID))
	fmt.Fprintf(b, "packageName: %s\n", orDash(h.PackageName))
	fmt.Fprintf(b, "exportedAt: %s\n", exportedAt.Format("2006-01-02 15:04:05"))
	fmt.Fprintln(b, "scope: archive")
	fmt.Fprintf(b, "platform: %s\n", orDash(h.Platform))
	fmt.Fprintf(b, "archiveDate: %s\n", day)
	fmt.Fprintf(b, "logFormatVersion: %d\n", h.LogFormat)
	fmt.Fprintf(b, "logVerbosity: %s\n", orDash(h.Verbosity))
	fmt.Fprintln(b, "exportTrigger: archive")
	fmt.Fprintf(b, "runId: %d\n", h.RunID)
	fmt.Fprintf(b, "bootId: %s\n", orDash(h.BootID))
	if h.DetailSinceMs > 0 {
		fmt.Fprintf(b, "detailSince: %d\n", h.DetailSinceMs)
	}
	fmt.Fprintf(b, "ring: capacity=%d used=%d oldestTs=%d dropped=%d\n", h.RingCapacity, h.RingUsed, h.RingOldestMs, h.RingDropped)
	fmt.Fprintf(b, "logDropped: %d\n", h.LogDropped)
	fmt.Fprintf(b, "criticalDropped: %d\n", h.CritDropped)
	if h.CritOverflowMs > 0 {
		fmt.Fprintf(b, "criticalOverflowAt: %d\n", h.CritOverflowMs)
	}
	fmt.Fprintf(b, "coverage: %s / %s\n", orDash(coverage[0]), orDash(coverage[1]))
	fmt.Fprintf(b, "auxCount: %d\n", len(aux))
	for _, s := range aux {
		fmt.Fprintf(b, "aux: %s bytes=%d\n", filepath.Base(s.Path), s.Bytes)
	}
	if len(unverified) > 0 {
		// 非空但无可信 UTC 时间戳的卷：按“宁可多带”纳入，但必须标记，
		// 否则研究侧无法区分“确实覆盖了这天”与“无法判定”。
		fmt.Fprintf(b, "unverifiedSegments: %d %s\n", len(unverified), strings.Join(unverified, ","))
	}
	fmt.Fprintln(b, archiveHeaderEnd)
}

func orDash(s string) string {
	if s == "" {
		return "-"
	}
	return s
}
