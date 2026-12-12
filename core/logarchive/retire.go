package logarchive

import (
	"os"
	"path/filepath"
	"strings"
	"time"
)

// Eviction 是一条淘汰记录（必须可观测：用户会以为日志自己消失了）。
type Eviction struct {
	Day    string
	Reason string // "days" | "size"
}

// Prune 按「保留天数 + 总容量」双闸门淘汰日包，返回被删记录。
// 淘汰顺序：先按天数（超过 KeepDays），再从最旧开始按容量削到 MaxBytes 以下。
func Prune(l Layout, now time.Time) ([]Eviction, error) {
	l = l.normalized()
	archives, err := ScanArchives(l)
	if err != nil {
		return nil, err
	}

	keep := l.keepDays()
	cutoff := StartOfDay(now, l.loc()).AddDate(0, 0, -(keep - 1))

	var out []Eviction
	var kept []ArchiveInfo
	for _, a := range archives {
		d, perr := time.ParseInLocation("2006-01-02", a.Day, l.loc())
		if perr != nil {
			continue // 不认识的文件不动它
		}
		if d.Before(cutoff) {
			if err := os.Remove(a.Path); err != nil {
				continue
			}
			out = append(out, Eviction{Day: a.Day, Reason: "days"})
			continue
		}
		kept = append(kept, a)
	}

	var total int64
	for _, a := range kept {
		total += a.Bytes
	}
	max := l.maxBytes()
	for i := 0; i < len(kept) && total > max; i++ {
		if err := os.Remove(kept[i].Path); err != nil {
			continue
		}
		total -= kept[i].Bytes
		out = append(out, Eviction{Day: kept[i].Day, Reason: "size"})
	}
	return out, nil
}

// LiveDay 是某一天的 live 分卷集合（用于淘汰）。
type LiveDay struct {
	Day   time.Time
	Paths []string
}

// ScanLiveDays 扫描 live 目录，按日期归组。
// 文件名形状：<stream>-<YYYYMMDD>-<0|1>.log；stream 自身含 '-'，所以从尾部解析。
func ScanLiveDays(l Layout) ([]LiveDay, error) {
	entries, err := os.ReadDir(l.LiveDir)
	if err != nil {
		if os.IsNotExist(err) {
			return nil, nil
		}
		return nil, err
	}
	byDay := make(map[string]*LiveDay)
	for _, e := range entries {
		name := e.Name()
		if !strings.HasSuffix(name, ".log") || strings.HasSuffix(name, ".tmp") {
			continue
		}
		base := strings.TrimSuffix(name, ".log")
		i := strings.LastIndex(base, "-")
		if i <= 0 {
			continue
		}
		half := base[i+1:]
		if half != "0" && half != "1" {
			continue
		}
		rest := base[:i]
		j := strings.LastIndex(rest, "-")
		if j <= 0 {
			continue
		}
		dateStr := rest[j+1:]
		if len(dateStr) != 8 {
			continue
		}
		d, perr := time.ParseInLocation("20060102", dateStr, l.loc())
		if perr != nil {
			continue
		}
		key := d.Format("2006-01-02")
		ld := byDay[key]
		if ld == nil {
			ld = &LiveDay{Day: d}
			byDay[key] = ld
		}
		ld.Paths = append(ld.Paths, filepath.Join(l.LiveDir, name))
	}
	out := make([]LiveDay, 0, len(byDay))
	for _, ld := range byDay {
		out = append(out, *ld)
	}
	return out, nil
}

// PruneLive 删掉已经不可能再被「最近 12 小时」引用的 live 分卷。
//
// 规则：某天 D 的分卷保留到 D+1 12:00（+1h 余量）。因为零点后的前 12 小时上传
// 窗口会跨天，会引用前一天的第二个分卷；12:00 之后窗口不再跨天，可以安全删除。
// 不按 mtime 判：用户改过时钟时 mtime 不可信，一律按文件名里的日期。
func PruneLive(l Layout, now time.Time) ([]string, error) {
	days, err := ScanLiveDays(l)
	if err != nil {
		return nil, err
	}
	var removed []string
	for _, ld := range days {
		expire := StartOfDay(ld.Day, l.loc()).AddDate(0, 0, 1).Add(liveKeepAfterDayEnd)
		if now.Before(expire) {
			continue
		}
		// 归档成功前不删分卷：live 是归档的**输入**，不是缓存。没有日包就留着
		// 等下一次补做 —— 宁可多占磁盘，也不能让证据在归档前消失。
		if st, err := os.Stat(ArchivePath(l, ld.Day)); err != nil || st.Size() == 0 {
			continue
		}
		for _, p := range ld.Paths {
			if err := os.Remove(p); err != nil {
				continue
			}
		}
		removed = append(removed, ld.Day.Format("2006-01-02"))
	}
	return removed, nil
}

// Usage 统计库占用：live 原始段 + archive 压缩日包。
//
// 两个数分开返回：压缩只改变 archive 的形态，不影响 live；只报总数会让
// 「压缩有没有生效」不可验证。
func Usage(l Layout) (live, archive int64, err error) {
	l = l.normalized()
	days, err := ScanLiveDays(l)
	if err != nil {
		return 0, 0, err
	}
	for _, d := range days {
		for _, p := range d.Paths {
			if st, e := os.Stat(p); e == nil && st.Mode().IsRegular() {
				live += st.Size()
			}
		}
	}
	as, err := ScanArchives(l)
	if err != nil {
		return live, 0, err
	}
	for _, a := range as {
		archive += a.Bytes
	}
	return live, archive, nil
}

// PruneToBudget 只按容量淘汰：从最旧整天开始删，直到占用 <= budget×90%。
//
// 与 Prune 的区别（契约 v1）：**时间不再触发删除**，只用于告警；容量是唯一
// 会真正删数据的原因。预算 <= 0 时不做任何事（未配置 = 不淘汰）。
func PruneToBudget(l Layout, budget int64) ([]Eviction, error) {
	if budget <= 0 {
		return nil, nil
	}
	l = l.normalized()
	archives, err := ScanArchives(l)
	if err != nil {
		return nil, err
	}
	live, total, err := Usage(l)
	if err != nil {
		return nil, err
	}
	total += live
	target := budget * 9 / 10
	var out []Eviction
	// ScanArchives 按日期升序：从最旧开始删。
	for _, a := range archives {
		if total <= target {
			break
		}
		if err := os.Remove(a.Path); err != nil {
			continue
		}
		total -= a.Bytes
		out = append(out, Eviction{Day: a.Day, Reason: "size"})
	}
	return out, nil
}
