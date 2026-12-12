package logring

import (
	"fmt"
	"strconv"
	"sync"
	"sync/atomic"
	"time"
)

// 队列容量。
//
// 为什么关键事件队列也是「有界」的：独立通道不等于不会丢。如果关键队列无界，
// 上游持续涌入 + 消费者跟不上时，内存会被吃光 —— 那比丢日志更糟。所以分层
// 保证是：
//
//   - 普通事件：允许丢，必计 Dropped；
//   - 关键事件：不会被普通风暴挤占，在容量与正常速率边界内优先交付；
//   - 关键队列自身也满：拒绝新行、计 CriticalDropped、记录首次溢出时刻，
//     并开一个背压窗口把普通事件全部拒收（腾出消费者），绝不静默、绝不无界增长。
const (
	QueueSlots         = 8192 // 普通道（约 2 MB）
	CriticalQueueSlots = 1024 // 关键道（约 256 KB）
	maxFormatLen       = 4096 // 格式化内存上界；256 B 最终截断由 Ring 做
	shedWindow         = 5 * time.Second
	sinkRetryBackoff   = 50 * time.Millisecond
)

// Sink 是写端（文件、管道、测试桩）。必须在单个 goroutine 上被调用。
type Sink interface {
	WriteLine(line []byte) error
}

// WriterStats 是写管道的自述统计（规格 §5 logDropped）。
// 两道的丢弃分开计数 —— 把它们混成一个数会让「关键证据丢了」被普通丢包淹没。
type WriterStats struct {
	Enqueued uint64
	Written  uint64
	Dropped  uint64 // 普通道丢弃（含满队与背压期拒收）
	Failed   uint64 // 写端报错次数
	QueueLen int
	Capacity int

	CriticalEnqueued uint64
	CriticalWritten  uint64
	CriticalDropped  uint64
	CriticalQueueLen int
	CriticalCapacity int
	// CriticalOverflowAtMs 是首次溢出时刻（unix ms），0 = 从未溢出。
	// 有它才能把「关键证据曾经不够用」变成可观测事实，而不是沉默。
	CriticalOverflowAtMs int64
}

// Writer 是有界异步写管道：两道队列 + 单消费者；Offer 只做一次拷贝 + 非阻塞入队。
type Writer struct {
	slotSize int
	q        *Ring // 普通道：满时丢新行
	cq       *Ring // 关键道：满时丢新行 + 开背压
	wake     chan struct{}
	done     chan struct{}
	w        sync.WaitGroup
	once     sync.Once
	sink     Sink

	enqueued    atomic.Uint64
	written     atomic.Uint64
	dropped     atomic.Uint64
	failed      atomic.Uint64
	critQueued  atomic.Uint64
	critWritten atomic.Uint64
	critDropped atomic.Uint64
	overflowAt  atomic.Int64 // unix ms，0 = 从未
	shedUntil   atomic.Int64 // unix ns，背压窗口结束时刻
}

// NewWriter 用默认容量创建并启动写管道；sink 为 nil 时只计数不写。
func NewWriter(sink Sink, queueSlots int) *Writer {
	return NewWriterSized(sink, queueSlots, SlotSize)
}

// NewWriterSized 用指定槽宽建写管道（结构化正文流用 4096 B 槽）。
// 槽数由调用方按内存预算折算，保证 slots × slotSize 不超标。
func NewWriterSized(sink Sink, queueSlots, slotSize int) *Writer {
	if queueSlots <= 0 {
		queueSlots = QueueSlots
	}
	return newWriterLanesSized(sink, queueSlots, CriticalQueueSlots, slotSize)
}

// newWriterLanes 允许测试缩小两道容量。
func newWriterLanes(sink Sink, normalSlots, criticalSlots int) *Writer {
	return newWriterLanesSized(sink, normalSlots, criticalSlots, SlotSize)
}

func newWriterLanesSized(sink Sink, normalSlots, criticalSlots, slotSize int) *Writer {
	if normalSlots <= 0 {
		normalSlots = QueueSlots
	}
	if criticalSlots <= 0 {
		criticalSlots = CriticalQueueSlots
	}
	w := &Writer{
		slotSize: slotSize,
		q:        NewRingSized(normalSlots, slotSize),
		cq:       NewRingSized(criticalSlots, slotSize),
		wake:     make(chan struct{}, 1),
		done:     make(chan struct{}),
		sink:     sink,
	}
	w.w.Add(1)
	go w.loop()
	return w
}

// Offer 入队一行普通事件；返回 false 表示被丢弃（满队或背压期）。永不阻塞。
func (w *Writer) Offer(line []byte) bool {
	if len(line) == 0 {
		return true
	}
	if until := w.shedUntil.Load(); until != 0 && time.Now().UnixNano() < until {
		w.dropped.Add(1)
		return false
	}
	if !w.q.TryAppend(line) {
		w.dropped.Add(1)
		return false
	}
	w.enqueued.Add(1)
	w.signal()
	return true
}

// OfferCritical 入队一行关键事件（S1/S2/S3、incident 段）。
// 不受普通道风暴与背压影响；只有关键道自己也满时才会返回 false。
func (w *Writer) OfferCritical(line []byte) bool {
	if len(line) == 0 {
		return true
	}
	if !w.cq.TryAppend(line) {
		w.critDropped.Add(1)
		w.noteOverflow()
		return false
	}
	w.critQueued.Add(1)
	w.signal()
	return true
}

// noteOverflow 记录首次溢出时刻，并开启背压窗口：这段时间里普通事件全部拒收，
// 把消费者让给关键道。背压是有界的（5 s），不会因为一次溢出永久静默。
func (w *Writer) noteOverflow() {
	now := time.Now()
	w.overflowAt.CompareAndSwap(0, now.UnixMilli())
	w.shedUntil.Store(now.Add(shedWindow).UnixNano())
}

// Close 抽干两道队列后停止（关键道优先）。
func (w *Writer) Close() {
	w.once.Do(func() { close(w.done) })
	w.w.Wait()
}

// Stats 返回写管道统计。
func (w *Writer) Stats() WriterStats {
	n, c := w.q.Stats(), w.cq.Stats()
	return WriterStats{
		Enqueued:             w.enqueued.Load(),
		Written:              w.written.Load(),
		Dropped:              w.dropped.Load(),
		Failed:               w.failed.Load(),
		QueueLen:             n.Len,
		Capacity:             n.Capacity,
		CriticalEnqueued:     w.critQueued.Load(),
		CriticalWritten:      w.critWritten.Load(),
		CriticalDropped:      w.critDropped.Load(),
		CriticalQueueLen:     c.Len,
		CriticalCapacity:     c.Capacity,
		CriticalOverflowAtMs: w.overflowAt.Load(),
	}
}

func (w *Writer) signal() {
	select {
	case w.wake <- struct{}{}:
	default: // 已有待处理唤醒，合并
	}
}

func (w *Writer) loop() {
	defer w.w.Done()
	scratch := make([]byte, w.slotSize)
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

// drain 严格优先关键道。普通道是可丢弃的 best-effort，允许被饿死。
func (w *Writer) drain(scratch []byte) {
	for {
		if n, ok := w.cq.Pop(scratch); ok {
			w.write(scratch[:n], true)
			continue
		}
		if n, ok := w.q.Pop(scratch); ok {
			w.write(scratch[:n], false)
			continue
		}
		return
	}
}

func (w *Writer) write(line []byte, critical bool) {
	if w.sink == nil {
		w.markWritten(critical)
		return
	}
	if err := w.sink.WriteLine(line); err != nil {
		// 写端失败绝不回涊给数据面：计数 + 短退避，避免热循环。
		w.failed.Add(1)
		time.Sleep(sinkRetryBackoff)
		return
	}
	w.markWritten(critical)
}

func (w *Writer) markWritten(critical bool) {
	if critical {
		w.critWritten.Add(1)
		return
	}
	w.written.Add(1)
}

// Meta 是每行前缀的元数据（规格 §2.3）。
type Meta struct {
	WallMs     int64
	MonoMs     int64
	BootID     string // ≤8 hex
	RunID      uint16
	SocketGen  uint64
	NodeGen    uint64
	IncidentID uint16
	Seq        uint64 // 每流自增行号；0 = 不写（内存环行）
	Trunc      bool   // 正文超预算被截断；写 trunc=1，避免「字段缺失」被当成真值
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
	// q= 是每流自增行号：缺号 = 真的丢过行，不依赖时间间隔判断。
	if m.Seq > 0 {
		dst = append(dst, ' ', 'q', '=')
		dst = strconv.AppendUint(dst, m.Seq, 10)
	}
	if m.Trunc {
		dst = append(dst, ' ', 't', 'r', 'u', 'n', 'c', '=', '1')
	}
	return dst
}

// Appendf 在 dst 后追加格式化文本；超过 maxFormatLen 时先截断。
func Appendf(dst []byte, format string, args ...any) []byte {
	start := len(dst)
	dst = fmt.Appendf(dst, format, args...)
	if len(dst)-start > maxFormatLen {
		dst = dst[:start+maxFormatLen]
	}
	return dst
}
