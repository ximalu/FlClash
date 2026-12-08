package logpipe

import (
	"errors"
	"fmt"
	"time"
)

// ErrCloseIncomplete 表示关闭时仍有事件没写出去，或排空超时。
// 调用方（VPN 停止路径）应把它当成事实上报，而不是静默忽略。
var ErrCloseIncomplete = errors.New("logpipe: close did not drain all events")

// CloseStats 是本次收尾的自述。
type CloseStats struct {
	Reason   string
	Duration time.Duration
	TimedOut bool

	// Undrained / UndrainedCritical = 已入队但没写出去的行数（含写端报错丢掉的行）。
	Undrained         int
	UndrainedCritical int

	WriteFailures  uint64 // 写端报错次数
	AfterSinkClose uint64 // 封盘后才到达的写入尝试
	StatesFlushed  int    // 收尾时从限流器补出的合并记录数
}

func (c CloseStats) ok() bool {
	return !c.TimedOut && c.Undrained == 0 && c.UndrainedCritical == 0
}

// Close 收尾。顺序是固定的，每一步都有理由：
//
//  1. 停止接收新事件（外部生产者从这里开始被拒，计数可见）
//  2. 停 ticker（不再有后台生产者）
//  3. 把限流器里已接受、尚未落地的合并状态补出来
//  4. 未结束的 incident 只能以 UNCONFIRMED_END 收尾（没看到恢复就不能声称恢复）
//  5. 落一行自述（丢弃/失败统计），保证它能进队列
//  6. 按流优先级排空（每条流内部关键道优先）
//  7. 刷 fsync + 关文件
//  8. 汇总「入队 - 已写」，没归零就返回 ErrCloseIncomplete
//
// 幂等：重复调用返回同一结果。
func (p *Pipeline) Close(reason string) error {
	p.closeMu.Lock()
	defer p.closeMu.Unlock()
	if p.finished {
		return p.closeErr
	}

	// 超时用真实时钟：注入的单调时钟只用于事件排序，不能用来等调度。
	startReal := time.Now()
	startMono := p.cfg.Mono()
	cs := CloseStats{Reason: reason}

	p.closed.Store(true)
	close(p.stop)
	<-p.tickDone

	cs.StatesFlushed = p.flushStatesForce()

	if d := p.closeIncident(reason); d.Closed {
		p.emitDecision(d, 0, reason, true)
	}

	before := p.Stats()
	p.emit(Diag, "LOG", "close begin reason=%s verbosity=%s dropped=%d critDropped=%d failed=%d states=%d",
		[]any{reason, p.cfg.Verbosity, before.NormalDropped, before.CriticalDropped, before.WriteFailures, cs.StatesFlushed}, true, true)

	deadline := startReal.Add(p.cfg.CloseTimeout)
	for _, s := range closeOrder {
		ln := p.byKey[s]
		if ln == nil {
			continue
		}
		if !p.drainLane(ln, deadline) {
			cs.TimedOut = true
		}
	}

	// 封盘：即使某条流排空超时也照常刷盘 —— guardedSink 已保证之后不会重开文件。
	for _, ln := range p.lanes {
		_ = ln.sink.seal()
	}

	for _, ln := range p.lanes {
		st := ln.w.Stats()
		cs.Undrained += int(st.Enqueued - st.Written)
		cs.UndrainedCritical += int(st.CriticalEnqueued - st.CriticalWritten)
		cs.WriteFailures += st.Failed
		cs.AfterSinkClose += ln.sink.afterClose.Load()
	}
	cs.Duration = p.cfg.Mono().Sub(startMono)

	p.closeStats.Store(&cs)
	p.finished = true
	if !cs.ok() {
		p.closeErr = fmt.Errorf("%w: normal=%d critical=%d timedOut=%v failed=%d reason=%s",
			ErrCloseIncomplete, cs.Undrained, cs.UndrainedCritical, cs.TimedOut, cs.WriteFailures, reason)
	}
	return p.closeErr
}

// drainLane 关闭一条流的写端并等它抽干；超时返回 false（不代表 goroutine 已退出）。
func (p *Pipeline) drainLane(ln *lane, deadline time.Time) bool {
	done := make(chan struct{})
	go func() {
		ln.w.Close()
		close(done)
	}()
	wait := time.Until(deadline)
	if wait <= 0 {
		return false
	}
	t := time.NewTimer(wait)
	defer t.Stop()
	select {
	case <-done:
		return true
	case <-t.C:
		return false
	}
}
