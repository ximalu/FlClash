// Package logring 实现 FlClashTier 日志系统的内存侧基础设施：固定槽位环形缓冲、
// 抖动合并限流器、有界异步写管道。
//
// 为什么单独成包（与 core/archive 同一理由）：纯逻辑，不依赖 android / cgo /
// mihomo / zerotier —— Linux 上 go test 秒级可验，不吃 Android 构建。
//
// 三条硬约束（规格 v3 §3 §4）：
//  1. 容量有界：环形 8,000 槽 × 256 B；写管道 8,192 槽。写满只覆盖或丢弃并计数，
//     绝不扩容 —— 日志系统不能自己变成新的故障源。
//  2. 调用方（网络数据面）永不阻塞：Append / Offer 只做一次内存拷贝 + 无阻塞入队，
//     写盘、gzip 全在独立 goroutine。
//  3. 抖动不许绕过限流：同一类别的状态反复变化被合并为一条，带变化次数与末态；
//     既保留转变证据，又不会退化成高频事件环。
package logring

import (
	"io"
	"sync"
)

// 环形缓冲的几何：256 B 槽位便于一次拷贝写完，且与格式化行的上限一致。
const (
	SlotSize  = 256
	SlotCount = 8000 // 8000 × 256 B ≈ 1.6 MB，见规格 §3
	maxLine   = SlotSize - 1
)

// Stats 是环形缓冲的自述统计，直接进诊断包 header（规格 §5 ring.*）。
type Stats struct {
	Len       int    // 当前有效槽数
	Capacity  int    // 总槽数
	Appended  uint64 // 累计写入尝试
	Dropped   uint64 // 被覆盖掉的条数（容量不是时间保证，必须可见）
	Truncated uint64 // 因超过 255 B 被截断的条数
}

// Ring 是预分配固定槽位的环形缓冲：写入零分配，满时覆盖最旧。
type Ring struct {
	mu        sync.Mutex
	slotSize  int      // 每槽字节数；默认 SlotSize，结构化正文（diag）用 4096
	buf       []byte   // slots × slotSize，一次性分配，之后不再增长
	lens      []uint16 // 每槽有效长度
	head      int      // 下一个写入位置
	n         int      // 有效槽数
	appended  uint64
	dropped   uint64
	truncated uint64
}

// NewRing 创建环形缓冲；slots <= 0 时用默认 SlotCount。
func NewRing(slots int) *Ring { return NewRingSized(slots, SlotSize) }

// NewRingSized 创建指定槽宽的环形缓冲。
//
// 为什么要可变槽宽：diag / app-diag 的一行是一整条 JSON（0.5–3 KB），
// 256 B 槽会把它截成「看起来字段缺失」的半条 JSON，比报错更难发现。
// 这两条流用 4096 B 槽、并且槽数相应减少，总内存不变量级。
func NewRingSized(slots, slotSize int) *Ring {
	if slots <= 0 {
		slots = SlotCount
	}
	if slotSize < 16 {
		slotSize = SlotSize
	}
	return &Ring{
		slotSize: slotSize,
		buf:      make([]byte, slots*slotSize),
		lens:     make([]uint16, slots),
	}
}

// Append 写入一行（满则覆盖最旧的一条并计 dropped）。
func (r *Ring) Append(line []byte) { r.append(line, true) }

// TryAppend 在满时丢弃新行而不覆盖，返回 false —— 写管道用这个语义。
func (r *Ring) TryAppend(line []byte) bool { return r.append(line, false) }

func (r *Ring) append(line []byte, overwrite bool) bool {
	if len(line) == 0 {
		return true
	}
	maxLine := r.slotSize - 1
	trunc := len(line) > maxLine
	if trunc {
		line = line[:maxLine]
	}
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.n == len(r.lens) && !overwrite {
		return false
	}
	slot := r.head
	if r.n == len(r.lens) {
		r.dropped++
	} else {
		r.n++
	}
	off := slot * r.slotSize
	copy(r.buf[off:off+r.slotSize], line)
	r.lens[slot] = uint16(len(line))
	r.head = (slot + 1) % len(r.lens)
	r.appended++
	if trunc {
		r.truncated++
	}
	return true
}

// Pop 取出最旧的一条到 dst（dst 长度须 >= SlotSize）。
func (r *Ring) Pop(dst []byte) (int, bool) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.n == 0 {
		return 0, false
	}
	slots := len(r.lens)
	oldest := (r.head - r.n + slots) % slots
	n := int(r.lens[oldest])
	if n > len(dst) {
		n = len(dst)
	}
	off := oldest * r.slotSize
	copy(dst, r.buf[off:off+n])
	r.lens[oldest] = 0
	r.n--
	if r.n == 0 {
		r.head = 0
	}
	return n, true
}

// Snapshot 按时间顺序把全部有效行写入 w，返回写出的行数。
// 只在提档 / 导出这类低频时刻调用，可以分配。
func (r *Ring) Snapshot(w io.Writer) (int, error) {
	r.mu.Lock()
	slots := len(r.lens)
	out := make([]byte, 0, r.n*(r.slotSize+1))
	start := (r.head - r.n + slots) % slots
	for i := 0; i < r.n; i++ {
		slot := (start + i) % slots
		off := slot * r.slotSize
		n := int(r.lens[slot])
		out = append(out, r.buf[off:off+n]...)
		out = append(out, '\n')
	}
	count := r.n
	r.mu.Unlock()
	if len(out) == 0 {
		return 0, nil
	}
	if _, err := w.Write(out); err != nil {
		return 0, err
	}
	return count, nil
}

// Stats 返回自述统计。
func (r *Ring) Stats() Stats {
	r.mu.Lock()
	defer r.mu.Unlock()
	return Stats{
		Len:       r.n,
		Capacity:  len(r.lens),
		Appended:  r.appended,
		Dropped:   r.dropped,
		Truncated: r.truncated,
	}
}
