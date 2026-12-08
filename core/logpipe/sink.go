package logpipe

import (
	"errors"
	"sync/atomic"

	"core/logarchive"
	"core/logring"
)

var errSinkClosed = errors.New("logpipe: sink already sealed")

// guardedSink 在管线封盘后拒绝写入。
//
// 为什么需要这一层：logarchive.FileSink 的语义是「Close 后再写会自动重开」（对 VPN
// 生命周期抖动容错）。但在管线收尾时，如果排空超时、写端 goroutine 还在跑，自动重开
// 会把文件重新创建出来，看起来像「关闭后还在写」。这一层把这种写入变成可计数的错误。
type guardedSink struct {
	inner  logring.Sink
	sealed atomic.Bool

	afterClose atomic.Uint64
	errs       atomic.Uint64
}

func (g *guardedSink) WriteLine(line []byte) error {
	if g.sealed.Load() {
		g.afterClose.Add(1)
		return errSinkClosed
	}
	if err := g.inner.WriteLine(line); err != nil {
		g.errs.Add(1)
		return err
	}
	return nil
}

// seal 先刷盘再关文件；重复调用无副作用。
func (g *guardedSink) seal() error {
	if g.sealed.Swap(true) {
		return nil
	}
	var err error
	if s, ok := g.inner.(interface{ Sync() error }); ok {
		if sErr := s.Sync(); sErr != nil {
			err = sErr
		}
	}
	if c, ok := g.inner.(interface{ Close() error }); ok {
		if cErr := c.Close(); cErr != nil && err == nil {
			err = cErr
		}
	}
	return err
}

func (g *guardedSink) stats() (logarchive.SinkStats, bool) {
	if s, ok := g.inner.(interface{ Stats() logarchive.SinkStats }); ok {
		return s.Stats(), true
	}
	return logarchive.SinkStats{}, false
}
