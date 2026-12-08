package logring

import (
	"fmt"
	"strconv"
	"sync"
	"sync/atomic"
	"time"
)

// QueueSlots 是异步写管道的默认容量（规格 §4：8,192 行）。
const QueueSlots = 8192

// maxFormatLen 是格式化时的内存上界；真正的 256 B 截断由 Ring 做并计数。
const maxFormatLen = 4096

// Sink 是写端（文件、管道、测试桩）。必须在单个 goroutine 上被调用。
type Sink interface {
	WriteLine(line []byte) error
}

// WriterStats 是写管道的自述统计（规格 §5 logDropped）。
type WriterStats struct {
	Enqueued uint64
	Written  uint64
	Dropped  uint64 // 队列满被丢弃（证据缺失必须可见）
	Failed   uint64 // 写端报错次数
	QueueLen int
	Capacity int
}

// Writer 是有界异步写管道：Offer 只做一次拷贝 + 非阻塞入队，绝不碰磁盘。
type Writer struct {
	q    *Ring
	wake chan struct{}
	done chan struct{}
	w    sync.WaitGroup
	once sync.Once
	sink Sink

	enqueued atomic.Uint64
	written  atomic.Uint64
	dropped  atomic.Uint64
	failed   atomic.Uint64
}

// NewWriter 创建并启动写管道；sink 为 nil 时只计数不写。
func NewWriter(sink Sink, queueSlots int) *Writer {
	if queueSlots <= 0 {
		queueSlots = QueueSlots
	}
	w := &Writer{
		q:    NewRing(queueSlots),
		wake: make(chan struct{}, 1),
		done: make(chan struct{}),
		sink: sink,
	}
	w.w.Add(1)
	go w.loop()
	return w
}

// Offer 入队一行；返回 false 表示队列已满、这行已被丢弃。永不阻塞。
func (w *Writer) Offer(line []byte) bool {
	if len(line) == 0 {
		return true
	}
	if !w.q.TryAppend(line) {
		w.dropped.Add(1)
		return false
	}
	w.enqueued.Add(1)
	select {
	case w.wake <- struct{}{}:
	default: // 已有待处理唤醒，合并
	}
	return true
}

// Close 抽干队列后停止。
func (w *Writer) Close() {
	w.once.Do(func() { close(w.done) })
	w.w.Wait()
}

// Stats 返回写管道统计。
func (w *Writer) Stats() WriterStats {
	s := w.q.Stats()
	return WriterStats{
		Enqueued: w.enqueued.Load(),
		Written:  w.written.Load(),
		Dropped:  w.dropped.Load(),
		Failed:   w.failed.Load(),
		QueueLen: s.Len,
		Capacity: s.Capacity,
	}
}

func (w *Writer) loop() {
	defer w.w.Done()
	scratch := make([]byte, SlotSize)
	for {
		w.drain(scratch)
		select {
		case <-w.wake:
		case <-w.done:
			w.drain(scratch) // 收尾抽干
			return
		}
	}
}

func (w *Writer) drain(scratch []byte) {
	for {
		n, ok := w.q.Pop(scratch)
		if !ok {
			return
		}
		if w.sink == nil {
			w.written.Add(1)
			continue
		}
		if err := w.sink.WriteLine(scratch[:n]); err != nil {
			// 写端失败绝不回涊给数据面：计数 + 短退避，避免热循环。
			w.failed.Add(1)
			time.Sleep(50 * time.Millisecond)
			continue
		}
		w.written.Add(1)
	}
}

// Meta 是每行前缀的元数据（规格 §2.3）；零值字段省略，保持行短。
type Meta struct {
	WallMs     int64
	MonoMs     int64
	BootID     string // ≤8 hex
	RunID      uint16
	SocketGen  uint64
	NodeGen    uint64
	IncidentID uint16
}

// AppendMeta 把元数据前缀追加到 dst，格式固定为 "w= m= b= r= s= n= i="。
func AppendMeta(dst []byte, m Meta) []byte {
	dst = append(dst, 'w', '=')
	dst = strconv.AppendInt(dst, m.WallMs, 10)
	dst = append(dst, ' ', 'm', '=')
	dst = strconv.AppendInt(dst, m.MonoMs, 10)
	if m.BootID != "" {
		dst = append(dst, ' ', 'b', '=')
		dst = append(dst, m.BootID...)
	}
	dst = append(dst, ' ', 'r', '=')
	dst = strconv.AppendUint(dst, uint64(m.RunID), 10)
	dst = append(dst, ' ', 's', '=')
	dst = strconv.AppendUint(dst, m.SocketGen, 10)
	dst = append(dst, ' ', 'n', '=')
	dst = strconv.AppendUint(dst, m.NodeGen, 10)
	dst = append(dst, ' ', 'i', '=')
	dst = strconv.AppendUint(dst, uint64(m.IncidentID), 10)
	return dst
}

// Appendf 在 dst 后追加格式化文本；超过 maxFormatLen 时先截断，
// 避免异常超长行把拷贝成本放大（256 B 的最终截断由 Ring 计数）。
func Appendf(dst []byte, format string, args ...any) []byte {
	start := len(dst)
	dst = fmt.Appendf(dst, format, args...)
	if len(dst)-start > maxFormatLen {
		dst = dst[:start+maxFormatLen]
	}
	return dst
}
