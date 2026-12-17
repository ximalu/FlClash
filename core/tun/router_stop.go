package tun

import (
	"sync"
	"time"
)

// routerStop 是一个数据面会话（flowRouter）唯一的停止协议。
//
// 背景（2026-12-16 现场，台账 #113）：旧实现把拆除写在
// sync.Once.Do(func(){ ... wg.Wait(); eng.Stop() }) 里，而调它的
// tunLoop / mihomoLoop / routePacket 本身就是 wg 成员 —— 回调等自己
// wg.Done，自死锁。后果：stopCh 关了（frameLoop 退出），eng.Stop() 永远
// 不执行 → engine 永远 RUNNING → 下一次 tun.Start 的 WaitEngineStopped
// 超时后 StartEngine 幂等拿回旧 engine、再挂一个 flowRouter → 两个
// frameLoop 平分同一个 eng.Frames() channel；旧 router 的 TUN fd 已失效
// （写 EIO），它拿到的那一半入向帧全丢 ≈ 50% 丢包，直到杀进程。
//
// 契约：
//   - request(reason) 幂等、不阻塞、任何 goroutine 可调（包括被追踪的
//     loop）。第一次的 reason 生效；关 StopCh()；调一次 unblock() 把
//     阻塞在 Read/Write 上的 loop 唤醒（SetReadDeadline / Shutdown …）。
//   - teardown 只在一条独立 finisher goroutine 里跑一次；它不在任何被
//     teardown 等待的 WaitGroup 里，所以被追踪的 goroutine 永远不等自己。
//   - waitFor(d) 最多等 d（d<=0 表示一直等）；true = 拆除已完成。
type routerStop struct {
	stopCh chan struct{}
	done   chan struct{}

	unblock  func()
	teardown func()

	mu      sync.Mutex
	reason  string
	stopped bool
	started time.Time

	teardownOnce sync.Once
}

func newRouterStop(unblock, teardown func()) *routerStop {
	return &routerStop{
		stopCh:   make(chan struct{}),
		done:     make(chan struct{}),
		unblock:  unblock,
		teardown: teardown,
	}
}

// StopCh 在 request 后被关闭；loop 的 select 监听它。
func (r *routerStop) StopCh() <-chan struct{} { return r.stopCh }

// Stopping reports whether request() has been called.
func (r *routerStop) Stopping() bool {
	r.mu.Lock()
	defer r.mu.Unlock()
	return r.stopped
}

// Reason 返回第一次 request 的 reason（request 之前为 ""）。
func (r *routerStop) Reason() string {
	r.mu.Lock()
	defer r.mu.Unlock()
	return r.reason
}

// elapsed 返回 request() 至今的时长（request 之前为 0）。
func (r *routerStop) elapsed() time.Duration {
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.started.IsZero() {
		return 0
	}
	return time.Since(r.started)
}

// request 启动停止流程：幂等、不阻塞。
func (r *routerStop) request(reason string) {
	r.mu.Lock()
	if r.stopped {
		r.mu.Unlock()
		return
	}
	r.stopped = true
	r.reason = reason
	r.started = time.Now()
	r.mu.Unlock()

	close(r.stopCh)
	if r.unblock != nil {
		r.unblock()
	}
	go r.finish()
}

func (r *routerStop) finish() {
	r.teardownOnce.Do(func() {
		if r.teardown != nil {
			r.teardown()
		}
		close(r.done)
	})
}

// waitFor 最多等 d 让拆除完成；d <= 0 表示一直等。
func (r *routerStop) waitFor(d time.Duration) bool {
	select {
	case <-r.done:
		return true
	default:
	}
	if d <= 0 {
		<-r.done
		return true
	}
	t := time.NewTimer(d)
	defer t.Stop()
	select {
	case <-r.done:
		return true
	case <-t.C:
		return false
	}
}

// waitGroupTimeout 等 wg 排空，最多等 d；true = 在 d 内排空。
// 给「可能卡在阻塞 Read 上的 io loop」用有界等待：不让一个卡死的读
// 挡住消费权归还与 engine 停止。
func waitGroupTimeout(wg *sync.WaitGroup, d time.Duration) bool {
	done := make(chan struct{})
	go func() {
		wg.Wait()
		close(done)
	}()
	t := time.NewTimer(d)
	defer t.Stop()
	select {
	case <-done:
		return true
	case <-t.C:
		return false
	}
}
