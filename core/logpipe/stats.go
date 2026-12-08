package logpipe

import (
	"core/logarchive"
	"core/logincident"
	"core/logring"
)

// StreamStats 是单条流的写端 + 写管道统计。
type StreamStats struct {
	Stream         Stream
	Writer         logring.WriterStats
	Sink           logarchive.SinkStats
	HasSinkStats   bool
	AfterSinkClose uint64
}

// Stats 是整条管线的自述。诊断包 header 的每一项都应该能在这里找到来源。
type Stats struct {
	Verbosity          string
	UptimeMs           int64
	Closed             bool
	Streams            []StreamStats
	RejectedAfterClose uint64

	NormalDropped        uint64
	CriticalDropped      uint64
	CriticalOverflowAtMs int64
	WriteFailures        uint64

	Ring           logring.Stats
	LimiterPending int
	Incident       logincident.Snapshot
	Close          CloseStats
}

// Stats 返回当前自述（可随时调用，不改变状态）。
func (p *Pipeline) Stats() Stats {
	s := Stats{
		Verbosity:          p.cfg.Verbosity,
		UptimeMs:           p.monoMs(),
		Closed:             p.closed.Load(),
		RejectedAfterClose: p.rejected.Load(),
		Ring:               p.ring.Stats(),
		LimiterPending:     p.lim.PendingCount(),
		Incident:           p.IncidentSnapshot(),
	}
	for _, ln := range p.lanes {
		ws := ln.w.Stats()
		sink, ok := ln.sink.stats()
		s.Streams = append(s.Streams, StreamStats{
			Stream:         ln.stream,
			Writer:         ws,
			Sink:           sink,
			HasSinkStats:   ok,
			AfterSinkClose: ln.sink.afterClose.Load(),
		})
		s.NormalDropped += ws.Dropped
		s.CriticalDropped += ws.CriticalDropped
		s.WriteFailures += ws.Failed
		if ws.CriticalOverflowAtMs != 0 && (s.CriticalOverflowAtMs == 0 || ws.CriticalOverflowAtMs < s.CriticalOverflowAtMs) {
			s.CriticalOverflowAtMs = ws.CriticalOverflowAtMs
		}
	}
	if c := p.closeStats.Load(); c != nil {
		s.Close = *c
	}
	return s
}

// Ring 暴露深字段小环（导出时倒出来用）。
func (p *Pipeline) Ring() *logring.Ring { return p.ring }
