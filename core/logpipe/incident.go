package logpipe

import (
	"core/logincident"
)

// 下面四个 Observe* 是调用方唯一需要知道的事实入口。
// 段行（first-fail / open / close）由管线自己写，调用方不需要再写一遍 ——
// 否则两处都会写，顺序和 id 迟早对不上。

// ObserveSendFailure 在 sendto 返回 ENETUNREACH / EPERM 后调用。
func (p *Pipeline) ObserveSendFailure(errno int) logincident.Decision {
	p.incMu.Lock()
	d := p.inc.ObserveSendFailure(errno, p.cfg.Mono())
	p.incMu.Unlock()
	p.noteIncident(d)
	p.emitDecision(d, errno, "", false)
	return d
}

// ObserveSendSuccess 在 sendto 成功后调用；dnatAdvanced 表示业务接收计数确实前进了。
func (p *Pipeline) ObserveSendSuccess(dnatAdvanced bool) logincident.Decision {
	p.incMu.Lock()
	d := p.inc.ObserveSendSuccess(dnatAdvanced, p.cfg.Mono())
	p.incMu.Unlock()
	p.noteIncident(d)
	p.emitDecision(d, 0, "", false)
	return d
}

// ObserveWatchdogAction 在引擎实际执行了判死/恢复动作（socket 重建、node 重建、
// peer 路径复位）后调用。仅检查、仅告警不得调用，否则「观察」会被记成「动作」。
func (p *Pipeline) ObserveWatchdogAction(kind string) logincident.Decision {
	p.incMu.Lock()
	d := p.inc.ObserveWatchdogAction(kind, p.cfg.Mono())
	p.incMu.Unlock()
	p.noteIncident(d)
	p.emitDecision(d, 0, kind, false)
	return d
}

// IncidentSnapshot 返回当前段状态（不改变状态）。
func (p *Pipeline) IncidentSnapshot() logincident.Snapshot {
	p.incMu.Lock()
	defer p.incMu.Unlock()
	return p.inc.Snapshot()
}

func (p *Pipeline) closeIncident(reason string) logincident.Decision {
	p.incMu.Lock()
	d := p.inc.Close(reason, p.cfg.Mono())
	p.incMu.Unlock()
	p.noteIncident(d)
	return d
}

func (p *Pipeline) noteIncident(d logincident.Decision) {
	if d.IncidentID != 0 {
		p.curIncident.Store(uint32(d.IncidentID))
	}
}

// emitDecision 把状态机的决策变成段行，全部走 Events 流的关键道（FIFO 保序）。
func (p *Pipeline) emitDecision(d logincident.Decision, errno int, kind string, force bool) {
	switch {
	case d.FirstFailure:
		p.emit(Events, "ZT-INC", "first-fail id=%d errno=%d mono=%d",
			[]any{d.IncidentID, errno, p.monoMs()}, true, force)
	case d.Opened:
		first := d.FirstFailMono.Sub(p.start).Milliseconds()
		if kind != "" {
			p.emit(Events, "ZT-INC", "open id=%d reason=%s firstFailMono=%d action=%s",
				[]any{d.IncidentID, d.Reason, first, kind}, true, force)
			return
		}
		p.emit(Events, "ZT-INC", "open id=%d reason=%s firstFailMono=%d errno=%d",
			[]any{d.IncidentID, d.Reason, first, errno}, true, force)
	case d.Closed:
		p.emit(Events, "ZT-INC", "close id=%d outcome=%s durationMs=%d reason=%s",
			[]any{d.IncidentID, outcomeName(d.Outcome), d.Duration.Milliseconds(), kind}, true, force)
	}
}

func outcomeName(o logincident.Outcome) string {
	switch o {
	case logincident.OutcomeRecovered:
		return "recovered"
	case logincident.OutcomeUnconfirmed:
		return "unconfirmed_end"
	}
	return "none"
}
