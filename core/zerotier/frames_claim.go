//go:build cgo

package zerotier

import (
	"errors"
	"fmt"
	"sync"
	"sync/atomic"
)

// ErrFramesConsumerBusy 表示这个 Engine 的 Frames() 通道已经有消费者。
//
// 2026-12-16 现场（台账 #113）：一次 VPN 重启留下旧的 flowRouter 还在读
// eng.Frames()，新 flowRouter 也挂上了同一个 channel。channel 是「交给其中
// 一个接收者」而不是广播 —— 两个 frameLoop 平分入向帧，旧 router 的 TUN fd
// 已失效（写 EIO）把它拿到的那一半丢掉 ≈ 50% 丢包，直到杀进程。
// 这里把「一个 Engine 只允许一个 frames 消费者」做成显式合约：第二个消费者
// 拿不到 token，调用方必须拒绝创建，而不是悄悄平分。
var ErrFramesConsumerBusy = errors.New("zerotier: engine already has a frames consumer")

// FrameConsumerToken 是 ClaimFrames 发出的所有权凭据：只有当前持有者的 token
// 能把消费权还回去（旧 router 的迟到 Release 不能清掉新持有者）。
type FrameConsumerToken struct {
	seq uint64
}

// Valid reports whether the token was issued by ClaimFrames.
func (t FrameConsumerToken) Valid() bool { return t.seq != 0 }

// framesClaim 是 Engine 上「唯一 frames 消费者」的槽位（纯状态，无 cgo）。
type framesClaim struct {
	mu     sync.Mutex
	seq    uint64
	active uint64
	tag    string
}

// ClaimFrames 取得 Frames() 的唯一消费权。已有人持有 → ErrFramesConsumerBusy。
// tag 只用于诊断与报错（如 "flow-router gen=7"）。
func (e *Engine) ClaimFrames(tag string) (FrameConsumerToken, error) {
	c := &e.framesClaim
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.active != 0 {
		return FrameConsumerToken{}, fmt.Errorf("%w (%s)", ErrFramesConsumerBusy, c.tag)
	}
	c.seq++
	c.active = c.seq
	c.tag = tag
	return FrameConsumerToken{seq: c.seq}, nil
}

// ReleaseFrames 归还消费权。token 不是当前持有者的（过期 / 重复）→ 空操作。
func (e *Engine) ReleaseFrames(tok FrameConsumerToken) {
	c := &e.framesClaim
	c.mu.Lock()
	defer c.mu.Unlock()
	if tok.seq == 0 || tok.seq != c.active {
		return
	}
	c.active = 0
	c.tag = ""
}

// FramesConsumerTag 返回当前消费者 tag（无消费者 = ""）。
func (e *Engine) FramesConsumerTag() string {
	c := &e.framesClaim
	c.mu.Lock()
	defer c.mu.Unlock()
	return c.tag
}

// engineGenSeq 给每次 StartEngine 新建的 Engine 发一个进程内序号，
// 用来把 [TUN] flow router 日志里的 engineGen 与 engine 生命周期对上。
var engineGenSeq atomic.Uint64

func nextEngineGen() uint64 { return engineGenSeq.Add(1) }

// EngineGen 返回这个 Engine 对象的进程内序号（从 1 开始）。
func (e *Engine) EngineGen() uint64 { return e.engineGen }
