package logpipe

import (
	"testing"
	"time"

	"core/logarchive"
	"core/logring"
)

type discardSink struct{ n int }

func (d *discardSink) WriteLine([]byte) error { d.n++; return nil }

func benchPipe(b *testing.B, streams []Stream) *Pipeline {
	b.Helper()
	root := b.TempDir()
	p, err := New(Config{
		Layout:       logarchive.Layout{LiveDir: root + "/live", ArchiveDir: root + "/archive", Location: time.UTC},
		Streams:      streams,
		Now:          time.Now,
		Mono:         time.Now,
		NewSink:      func(Stream) logring.Sink { return &discardSink{} },
		QueueSlots:   65536,
		CloseTimeout: 2 * time.Second,
	})
	if err != nil {
		b.Fatal(err)
	}
	return p
}

// 普通事件一行（格式化 + 入队）的成本。数据面会走这条路。
func BenchmarkEventLine(b *testing.B) {
	p := benchPipe(b, []Stream{Datapath})
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		p.Event(Datapath, "DP", "frames=%d rx=%d snat=%d dnat=%d", i, i*2, i, i)
	}
	b.StopTimer()
	_ = p.Close("bench")
}

func BenchmarkCriticalLine(b *testing.B) {
	p := benchPipe(b, []Stream{Events})
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		p.Critical(Events, "ZT-INC", "first-fail errno=%d mono=%d", 101, i)
	}
	b.StopTimer()
	_ = p.Close("bench")
}

// 关闭后写入的拒绝成本（应接近空操作，数据面在关机阶段不应被拖慢）。
func BenchmarkEventAfterClose(b *testing.B) {
	p := benchPipe(b, []Stream{Datapath})
	_ = p.Close("bench")
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		p.Event(Datapath, "DP", "i=%d", i)
	}
}
