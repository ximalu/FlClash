package logring

import (
	"testing"
	"time"
)

// benchLine 是按真实格式拼好的一行（元数据 + 失败摘要），约 120 B。
var benchLine = []byte("w=1796700000000 m=12345 b=deadbeef r=3 s=466 n=10 i=0 [ZT-SOCKET] sendto failed errno=ENETUNREACH(101) dst=1.2.3.4:9993 consec=3 sinceMs=2100")

func BenchmarkRingAppend(b *testing.B) {
	r := NewRing(SlotCount)
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		r.Append(benchLine)
	}
}

// 满环覆盖路径：风暴下真正走的就是这条。
func BenchmarkRingAppendWrapped(b *testing.B) {
	r := NewRing(64)
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		r.Append(benchLine)
	}
}

// 模拟数据面：只入队，不碰磁盘（普通道）。
func BenchmarkWriterOfferStorm(b *testing.B) {
	w := NewWriter(nil, QueueSlots)
	defer w.Close()
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		w.Offer(benchLine)
	}
}

// 关键道入队（含背压窗口检查）。
func BenchmarkWriterOfferCritical(b *testing.B) {
	w := NewWriter(nil, QueueSlots)
	defer w.Close()
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		w.OfferCritical(benchLine)
	}
}

// 抖动风暴：每次调用都变值 + 每次都 flush。
func BenchmarkLimiterFlap(b *testing.B) {
	l := NewLimiter()
	now := t0
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		now = now.Add(time.Millisecond)
		v := "A"
		if i%2 == 1 {
			v = "B"
		}
		l.Offer("pick", v, now)
		l.Flush(now)
	}
}
