//go:build cgo

package zerotier

import (
	"sync"
	"sync/atomic"
	"testing"
	"time"
)

// R-1 回归（台账 #80）：并发 StartEngine 与 RestartNode 同时发生时，
// 必须始终返回同一个 Engine 对象，不得新建第二个、也不得永久阻塞。
func TestStartEngineKeepsSingleOwnerDuringRestarts(t *testing.T) {
	home := t.TempDir()
	cfg := testConfig(pickFreePort(t))
	e1, err := StartEngine(cfg, nil, home)
	if err != nil {
		t.Fatalf("start: %v", err)
	}
	defer e1.Stop()

	var stop atomic.Bool
	var different, failed atomic.Int64
	var wg sync.WaitGroup
	for i := 0; i < 4; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for !stop.Load() {
				e, err := StartEngine(cfg, nil, home)
				switch {
				case err != nil:
					if failed.Add(1) <= 3 {
						t.Logf("concurrent StartEngine error: %v", err)
					}
				case e != e1:
					different.Add(1)
				}
				time.Sleep(time.Millisecond)
			}
		}()
	}

	for i := 0; i < 8; i++ {
		if err := e1.RestartNode("race-test"); err != nil {
			t.Logf("restart %d: %v", i, err)
		}
	}
	stop.Store(true)
	wg.Wait()

	if n := different.Load(); n > 0 {
		t.Fatalf("R-1 regression: %d concurrent StartEngine calls returned a different Engine", n)
	}
	if n := failed.Load(); n > 0 {
		t.Fatalf("R-1 regression: %d concurrent StartEngine calls failed while a valid owner existed", n)
	}
}

func TestStartEngineWaitsForTransitionWithoutHanging(t *testing.T) {
	home := t.TempDir()
	cfg := testConfig(pickFreePort(t))
	e1, err := StartEngine(cfg, nil, home)
	if err != nil {
		t.Fatalf("start: %v", err)
	}
	defer e1.Stop()

	done := make(chan struct{})
	go func() {
		defer close(done)
		if err := e1.RestartNode("wait-test"); err != nil {
			t.Logf("restart: %v", err)
		}
	}()

	start := time.Now()
	e2, err := StartEngine(cfg, nil, home)
	if err != nil {
		t.Fatalf("concurrent start: %v", err)
	}
	if e2 != e1 {
		t.Fatalf("R-1 regression: got a different Engine %p (want %p)", e2, e1)
	}
	if d := time.Since(start); d > lifecycleWaitTimeout+time.Second {
		t.Fatalf("concurrent start took %v (timeout %v)", d, lifecycleWaitTimeout)
	}
	<-done
}

func TestWaitBoundedTimesOut(t *testing.T) {
	ch := make(chan struct{})
	start := time.Now()
	if err := waitBounded(ch, 40*time.Millisecond); err != errLifecycleTimeout {
		t.Fatalf("err = %v, want errLifecycleTimeout", err)
	}
	if d := time.Since(start); d > time.Second {
		t.Fatalf("waitBounded took %v", d)
	}
	if err := waitBounded(nil, time.Second); err != errLifecycleBusy {
		t.Fatalf("nil channel err = %v, want errLifecycleBusy", err)
	}
}

// 总预算：轮数 × 单次上限只是理论上界（16 × 5 s），实际等待必须被
// lifecycleTotalBudget 卡住，否则一次 TUN 启动可能被拖到 80 s。
func TestWaitForHonorsTotalBudget(t *testing.T) {
	ch := make(chan struct{})

	// 预算已过期：立刻返回 busy，不去等单次上限。
	start := time.Now()
	if err := waitLifecycle(ch, time.Now().Add(-time.Millisecond)); err != errLifecycleBusy {
		t.Fatalf("expired budget err = %v, want errLifecycleBusy", err)
	}
	if d := time.Since(start); d > 100*time.Millisecond {
		t.Fatalf("expired budget took %v", d)
	}

	// 剩余预算小于单次上限：按剩余预算返回，而不是 5 s。
	start = time.Now()
	if err := waitLifecycle(ch, time.Now().Add(60*time.Millisecond)); err != errLifecycleTimeout {
		t.Fatalf("budget-capped err = %v, want errLifecycleTimeout", err)
	}
	if d := time.Since(start); d > time.Second {
		t.Fatalf("budget-capped wait took %v", d)
	}

	// 预算充足且通道已关闭：正常路径不额外等待。
	closed := make(chan struct{})
	close(closed)
	if err := waitLifecycle(closed, time.Now().Add(lifecycleTotalBudget)); err != nil {
		t.Fatalf("closed channel err = %v", err)
	}
}

func TestTransitionClosesExactlyOnce(t *testing.T) {
	e := &Engine{}
	tr := e.beginTransition()
	if tr == nil || tr.done == nil {
		t.Fatal("beginTransition returned nil")
	}
	tr.close()
	tr.close() // 第二次必须无害（once）
	select {
	case <-tr.done:
	default:
		t.Fatal("transition not closed")
	}
	if e.currentTransition() != tr {
		t.Fatal("currentTransition mismatch")
	}
}
