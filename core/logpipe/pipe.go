// Package logpipe 把三个基础包组装成一条可用的日志管线：
//
//	logring      有界异步写（普通 / 关键两道 + 抖动限流 + 深字段小环）
//	logarchive   12h 分卷写端（FileSink）
//	logincident  故障段状态机
//
// 本包只负责「组装 + 收尾 + 自述」，不含任何网络代码：engine.go 接线是下一步。
//
// 三条硬约束：
//  1. Close 不是「关文件」：先停止接收，再按流优先级排空（关键道优先）；没写出去的
//     行数必须能读出来 —— 不允许队列里还有关键事件却返回 nil。
//  2. incident 不是第二套事实来源：它只根据调用方给的事实开段/关段；段行
//     （first-fail / open / close）全部走同一条关键道，FIFO 保序，不会因为普通
//     风暴或调度顺序出现「先 close 后 open」。
//  3. 管线自身故障必须可见：丢弃、写失败、关闭未排空、关闭超时都进 Stats()，
//     并在关闭前落一行自述，避免诊断包「看起来完整」。
package logpipe

import (
	"os"
	"sync"
	"sync/atomic"
	"time"

	"core/logarchive"
	"core/logincident"
	"core/logring"
)

// Stream 是日志流的名字，直接当文件名前缀（<stream>-<YYYYMMDD>-<0|1>.log）。
type Stream string

const (
	Events   Stream = "zt-events"
	Datapath Stream = "zt-datapath"
	Diag     Stream = "zt-diag"
	AppDiag  Stream = "app-diag"
)

// closeOrder 是排空顺序：先落「事故证据可能所在」的流，再落采样量大的流。
var closeOrder = []Stream{Events, Diag, Datapath, AppDiag}

// maxLineBytes 是单行上限。Ring 槽位是 256 B，超出会被截断；这里先按 240 截消息，
// 保证 meta 后缀（关联 incident / 代次的那部分）不被截掉。
const maxLineBytes = 240

// streamLineBytes 是「结构化正文」流的单行上限。
//
// diag / app-diag 的正文是一整条 JSON（实测 0.5–3 KB）。按 240 B 截会把字段
// 截掉一半，解析时表现为「字段缺失」而不是「行被截断」—— 这是最难发现的一类
// 数据损失，所以这两条流单独给 4 KB（与 maxFormatLen 对齐）。
const streamLineBytes = 4096

// datapathLineBytes 是数据面摘要的单行预算。
//
// 这一行的正文约 600–800 B（25 个计数 + phys + peerRx）。若沿用事件流的 240 B，
// 会被截成半行并标 trunc=1 —— 实测这等于把 snat/dnat/peerRx 全部丢掉。
// 2048 B × 1024 槽 = 2 MB，与原来 8192×256 的内存相当。
const datapathLineBytes = 2048

// datapathQueueSlots 是数据面摘要流的队列槽数（1/s 峰值，1024 槽 ≈ 17 分钟缓冲）。
const datapathQueueSlots = 1024

// structuredQueueSlots 是 diag / app-diag 的队列槽数。
// 4096 B × 256 槽 = 1 MB/流；这两条流是 1 行/分钟级，256 槽 ≈ 4 小时缓冲。
const structuredQueueSlots = 256

// Config 是管线参数。零值字段会被填上默认值。
type Config struct {
	Layout    logarchive.Layout
	RunID     uint16
	BootID    string
	Verbosity string // "brief" / "detail"，只用于自述

	Streams []Stream // 默认四条全开

	// Gens 返回当前 socketGen / nodeGen（可为 nil）。
	Gens func() (socketGen, nodeGen uint64)
	// Now / Mono 可注入：测试里用假时钟，生产用 time.Now。
	Now  func() time.Time
	Mono func() time.Time
	// NewSink 可注入（测试桩）；nil 时用 logarchive.NewFileSink。
	NewSink func(Stream) logring.Sink

	QueueSlots   int
	CloseTimeout time.Duration
	Incident     logincident.Config
	// Limiter 可注入；nil 时用 logring 默认参数（5 s / 10 s / 30 s）。
	Limiter *logring.Limiter
	// RingSlots 是深字段小环的槽数，0 = logring.SlotCount（≈1.6 MB）。
	RingSlots int
}

type lane struct {
	stream Stream
	w      *logring.Writer
	sink   *guardedSink
	seq    atomic.Uint64 // 每流自增行号（meta q=）
}

// Pipeline 是一条运行中的日志管线。并发安全（内部加锁 / 原子量）。
type Pipeline struct {
	cfg   Config
	start time.Time
	lanes []*lane
	byKey map[Stream]*lane
	ring  *logring.Ring
	lim   *logring.Limiter

	incMu sync.Mutex
	inc   *logincident.Machine

	curIncident atomic.Uint32 // 最近一次决策里的段号（只用于行前缀）
	closed      atomic.Bool
	rejected    atomic.Uint64 // 关闭后仍尝试写入的条数

	stop     chan struct{}
	tickDone chan struct{}

	closeMu    sync.Mutex // 串行化 Close
	finished   bool
	closeErr   error
	closeStats atomic.Pointer[CloseStats]
}

// New 创建管线：建目录、开四条流的写端、启动限流 flush 的 ticker。
func New(cfg Config) (*Pipeline, error) {
	cfg = withDefaults(cfg)
	if err := os.MkdirAll(cfg.Layout.LiveDir, 0o750); err != nil {
		return nil, err
	}
	p := &Pipeline{
		cfg:      cfg,
		start:    cfg.Mono(),
		byKey:    make(map[Stream]*lane, len(cfg.Streams)),
		ring:     logring.NewRing(cfg.RingSlots),
		lim:      cfg.Limiter,
		inc:      logincident.New(cfg.RunID, cfg.Incident),
		stop:     make(chan struct{}),
		tickDone: make(chan struct{}),
	}
	for _, s := range cfg.Streams {
		var inner logring.Sink
		if cfg.NewSink != nil {
			inner = cfg.NewSink(s)
		} else {
			// 命名与行前缀必须用同一个时钟（见 NewFileSinkAt 的注释）。
			inner = logarchive.NewFileSinkAtRun(cfg.Layout, string(s), cfg.Now, cfg.RunID)
		}
		g := &guardedSink{inner: inner}
		slots, slotSize := cfg.QueueSlots, logring.SlotSize
		if s == Diag || s == AppDiag {
			slots, slotSize = structuredQueueSlots, streamLineBytes
		}
		if s == Datapath {
			slots, slotSize = datapathQueueSlots, datapathLineBytes
		}
		ln := &lane{stream: s, sink: g, w: logring.NewWriterSized(g, slots, slotSize)}
		p.lanes = append(p.lanes, ln)
		p.byKey[s] = ln
	}
	go p.tickLoop()
	return p, nil
}

func withDefaults(cfg Config) Config {
	if len(cfg.Streams) == 0 {
		cfg.Streams = []Stream{Events, Datapath, Diag, AppDiag}
	}
	if cfg.Now == nil {
		cfg.Now = time.Now
	}
	if cfg.Mono == nil {
		cfg.Mono = time.Now
	}
	if cfg.QueueSlots <= 0 {
		cfg.QueueSlots = logring.QueueSlots
	}
	if cfg.CloseTimeout <= 0 {
		cfg.CloseTimeout = 5 * time.Second
	}
	if cfg.Verbosity == "" {
		cfg.Verbosity = "brief"
	}
	if cfg.Limiter == nil {
		cfg.Limiter = logring.NewLimiter()
	}
	return cfg
}

// Event 写一条普通事件（可丢，丢弃计数可见）。关闭后返回 false。
func (p *Pipeline) Event(s Stream, tag string, format string, args ...any) bool {
	return p.emit(s, tag, format, args, false, false)
}

// Critical 写一条关键事件（独立通道，不与普通风暴争抢）。关闭后返回 false。
// incident 段行（first-fail / open / close）、S1/S2/S3 必须走这里。
func (p *Pipeline) Critical(s Stream, tag string, format string, args ...any) bool {
	return p.emit(s, tag, format, args, true, false)
}

// Deep 把一条深字段记录写进 1.6 MB 小环（不进磁盘、不占写管道）。
// 关闭后返回 false —— 关闭期间不再接受新的观察。
func (p *Pipeline) Deep(tag string, format string, args ...any) bool {
	if p.closed.Load() {
		p.rejected.Add(1)
		return false
	}
	p.ring.Append(p.buildLine(tag, format, args...))
	return true
}

func (p *Pipeline) emit(s Stream, tag string, format string, args []any, critical, force bool) bool {
	if !force && p.closed.Load() {
		p.rejected.Add(1)
		return false
	}
	ln := p.byKey[s]
	if ln == nil {
		return false
	}
	line := p.buildLineFor(s, ln.seq.Add(1), tag, format, args...)
	if critical {
		return ln.w.OfferCritical(line)
	}
	return ln.w.Offer(line)
}

// buildLine 组装 "<本地时间> [TAG] msg | w= m= b= r= s= n= i="。
//
// 行首必须是可读的本地时间：logarchive 的日包覆盖时间就是从行首 19 字节解析的。
func (p *Pipeline) buildLine(tag, format string, args ...any) []byte {
	return p.buildLineFor("", 0, tag, format, args...)
}

// buildLineFor 按流决定单行预算：结构化正文（diag / app-diag）给 4 KB，
// 其余保持 240 B。s 为空表示内存环（深字段），沿用 240 B。
func (p *Pipeline) buildLineFor(s Stream, seq uint64, tag, format string, args ...any) []byte {
	now := p.cfg.Now()
	var sg, ng uint64
	if p.cfg.Gens != nil {
		sg, ng = p.cfg.Gens()
	}
	m := logring.Meta{
		WallMs:     now.UnixMilli(),
		MonoMs:     p.monoMs(),
		BootID:     p.cfg.BootID,
		RunID:      p.cfg.RunID,
		SocketGen:  sg,
		NodeGen:    ng,
		IncidentID: uint16(p.curIncident.Load()),
		Seq:        seq,
	}
	meta := logring.AppendMeta(nil, m)

	line := make([]byte, 0, 256)
	// 行首时间必须是 **UTC**：现有 Go 侧日志（`[ZT] datapath` 等）就是 UTC，而 Dart
	// 的 `dateTime` 是本地时间；取件端靠 _TS_DP 对 datapath 行做 +8h 换算。管线再引入
	// 一套本地刻度，同一份文件就会出现两种时间基准——这是分析阶段最难发现的一类错。
	line = now.UTC().AppendFormat(line, "2006-01-02 15:04:05")
	// 显式 UTC 标记：不带 Z 时，读的人只能靠约定猜时区（历史事故：本地/UTC 两套
	// 刻度混进同一份文件）。消费方正则一律写成 `...:SSZ? ` 以兼容新旧。
	line = append(line, 'Z')
	line = append(line, ' ', '[')
	line = append(line, tag...)
	line = append(line, ']', ' ')
	limit := maxLineBytes
	if s == Diag || s == AppDiag {
		limit = streamLineBytes
	}
	if s == Datapath {
		limit = datapathLineBytes
	}
	// 预留 8 B 给可能追加的 trunc=1，避免截断标记本身把行撑破上限。
	budget := limit - len(line) - len(meta) - 3 - 8 // " | " + "\n" + " trunc=1"
	if budget < 16 {
		budget = 16
	}
	msg := logring.Appendf(nil, format, args...)
	truncated := len(msg) > budget
	if truncated {
		msg = msg[:budget]
		// 截断必须自述：否则分析侧只会看到「字段缺失」，把它当成真值。
		m.Trunc = true
		meta = logring.AppendMeta(nil, m)
	}
	line = append(line, msg...)
	line = append(line, ' ', '|', ' ')
	line = append(line, meta...)
	return append(line, '\n')
}

// monoMs 是「自管线启动起的毫秒数」，与 incident 内部使用的时间基准一致。
func (p *Pipeline) monoMs() int64 {
	return p.cfg.Mono().Sub(p.start).Milliseconds()
}

// ObserveState 提交一个状态类别的当前值（选网结果、errno、目标端点…）。
// 抖动会被合并：第一次变化立即输出，短时间反复变化保留末态与合并次数。
func (p *Pipeline) ObserveState(cat, value string) bool {
	emit, ok := p.lim.Offer(cat, value, p.cfg.Mono())
	if !ok {
		return false
	}
	return p.emitState(emit, false)
}

func (p *Pipeline) emitState(e logring.Emit, force bool) bool {
	return p.emit(Events, "STATE", "cat=%s value=%s merged=%d sinceMono=%d",
		[]any{e.Category, e.Value, e.Merged, e.Since.Sub(p.start).Milliseconds()}, false, force)
}

// tickLoop 周期性把限流器里已经稳定的 pending 记录落盘（规格建议 200 ms）。
func (p *Pipeline) tickLoop() {
	defer close(p.tickDone)
	t := time.NewTicker(200 * time.Millisecond)
	defer t.Stop()
	for {
		select {
		case <-p.stop:
			return
		case <-t.C:
			p.flushStates()
		}
	}
}

// flushStates 把限流器里可落地的记录取出来写入（关闭前也会调一次）。
func (p *Pipeline) flushStates() int {
	n := 0
	for _, e := range p.lim.Flush(p.cfg.Mono()) {
		if p.emitState(e, false) {
			n++
		}
	}
	return n
}

// flushStatesForce 与 flushStates 相同，但绕过「已关闭」检查：这些记录在关闭前
// 已经被限流器接受，属于「已接受的事件」，必须落盘。
func (p *Pipeline) flushStatesForce() int {
	n := 0
	for _, e := range p.lim.Flush(p.cfg.Mono()) {
		if p.emitState(e, true) {
			n++
		}
	}
	return n
}
