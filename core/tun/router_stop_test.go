package tun

import (
	"sync"
	"sync/atomic"
	"testing"
	"time"
)

// 反例回归（台账 #113）：旧 shutdown() 在 sync.Once 回调里 wg.Wait()，而调它
// 的 goroutine 本身就在 wg 里 → 自死锁（stopCh 关了，eng.Stop 永不执行，
// engine 永远 RUNNING，下一次 establishment 再挂一个 frames 消费者）。
// 这里模拟：被追踪的 goroutine 醒来后自己调 request()，拆除必须照样完成。
func TestRouterStopRequestFromTrackedGoroutineDoesNotDeadlock(t *testing.T) {
	var wg sync.WaitGroup
	wake := make(chan struct{})
	var teardownCalls atomic.Int32

	rs := newRouterStop(
		func() { close(wake) },
		func() {
			wg.Wait()
			teardownCalls.Add(1)
		},
	)

	wg.Add(1)
	go func() {
		defer wg.Done()
		<-wake
		rs.request("tun-read-err") // 旧实现在这里等自己 wg.Done
	}()

	rs.request("session-close")
	if !rs.waitFor(2 * time.Second) {
		t.Fatal("teardown did not finish within 2s (self-deadlock regression)")
	}
	if got := rs.Reason(); got != "session-close" {
		t.Fatalf("first reason must win: got %q", got)
	}
	if teardownCalls.Load() != 1 {
		t.Fatalf("teardown ran %d times, want 1", teardownCalls.Load())
	}

	// 重复 request 不得再跑 teardown，也不得改 reason。
	rs.request("late-reason")
	time.Sleep(20 * time.Millisecond)
	if teardownCalls.Load() != 1 || rs.Reason() != "session-close" {
		t.Fatalf("second request changed state: calls=%d reason=%q", teardownCalls.Load(), rs.Reason())
	}
}

func TestRouterStopWaitForReturnsFalseOnTimeout(t *testing.T) {
	release := make(chan struct{})
	rs := newRouterStop(func() {}, func() { <-release })
	rs.request("external-stop")
	if rs.waitFor(50 * time.Millisecond) {
		t.Fatal("waitFor returned true while teardown is blocked")
	}
	close(release)
	if !rs.waitFor(time.Second) {
		t.Fatal("waitFor did not observe completed teardown")
	}
}

func TestWaitGroupTimeout(t *testing.T) {
	var wg sync.WaitGroup
	wg.Add(1)
	if waitGroupTimeout(&wg, 30*time.Millisecond) {
		t.Fatal("returned true while a goroutine is still tracked")
	}
	wg.Done()
	if !waitGroupTimeout(&wg, time.Second) {
		t.Fatal("returned false after WaitGroup drained")
	}
}
