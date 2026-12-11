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

// Segment 是进入日包的一段数据。
//
// 默认是 live 分卷（Legacy=false，整文件收录）；Legacy=true 时表示
// logs/ 下旧格式滚动文件的当日切片，只收录 [From, To) 区间内的行。
type Segment struct {
	Stream string
	Path   string
	Bytes  int64

	Legacy bool
	From   time.Time
	To     time.Time
}

// DaySegments 返回某天进入日包的段（按 Streams 顺序）。
//
// 每条流优先用 live 分卷；当该流当天**没有任何 live 数据**时，回退到旧格式
// 滚动文件（zt-datapath.log / zt-diag.log / app-diag.log）的当日切片。
//
// 为什么要回退：新管线只有 zt-events 接了写入端，另外三条流仍写在旧文件里。
// 没有回退时，日包只剩事件流（实测 15–68 KB），无法回答换网生命周期问题。
//
// 为什么按流回退而不是全部拼接：接线完成后该流会有 live 数据，回退自动失效，
// 不需要额外的开关；同时也避免新旧两份同一数据同时进包造成重复。
//
// 旧 zt-events.log 不参与回退：live 已覆盖事件流，加进去只会重复。
func DaySegments(l Layout, day time.Time) ([]Segment, error) {
	l = l.normalized()
	base := StartOfDay(day, l.loc())
	dayEnd := base.AddDate(0, 0, 1)
	var out []Segment
	for _, stream := range l.Streams {
		var live []Segment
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
			live = append(live, Segment{Stream: stream, Path: p, Bytes: st.Size()})
		}
		if len(live) > 0 {
			out = append(out, live...)
			continue
		}
		legacy, err := legacySegments(l, stream, base, dayEnd)
		if err != nil {
			return nil, err
		}
		out = append(out, legacy...)
	}
	return out, nil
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
func (h Header) writeLines(b *strings.Builder, exportedAt time.Time, day string, aux []Segment, coverage [2]string) {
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
	fmt.Fprintln(b, archiveHeaderEnd)
}

func orDash(s string) string {
	if s == "" {
		return "-"
	}
	return s
}
