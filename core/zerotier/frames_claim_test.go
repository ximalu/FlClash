//go:build cgo

package zerotier

import (
	"errors"
	"testing"
)

// 反例回归（台账 #113）：同一 Engine 上第二个 frames 消费者必须被拒绝；
// 旧持有者的迟到释放不得清掉新持有者的所有权。
func TestClaimFramesIsExclusive(t *testing.T) {
	e := &Engine{}

	tok1, err := e.ClaimFrames("router gen=1")
	if err != nil || !tok1.Valid() {
		t.Fatalf("first claim: tok=%+v err=%v", tok1, err)
	}
	if _, err := e.ClaimFrames("router gen=2"); !errors.Is(err, ErrFramesConsumerBusy) {
		t.Fatalf("second claim err = %v, want ErrFramesConsumerBusy", err)
	}
	if got := e.FramesConsumerTag(); got != "router gen=1" {
		t.Fatalf("tag = %q", got)
	}

	e.ReleaseFrames(tok1)
	e.ReleaseFrames(tok1) // 重复释放：幂等
	tok2, err := e.ClaimFrames("router gen=2")
	if err != nil {
		t.Fatalf("claim after release: %v", err)
	}

	// 迟到 / 错位释放：tok1 已过期，不能把 tok2 的所有权清掉。
	e.ReleaseFrames(tok1)
	if _, err := e.ClaimFrames("router gen=3"); !errors.Is(err, ErrFramesConsumerBusy) {
		t.Fatalf("stale token released the new owner: err=%v", err)
	}
	e.ReleaseFrames(tok2)
	if tok3, err := e.ClaimFrames("router gen=3"); err != nil || !tok3.Valid() {
		t.Fatalf("claim after tok2 release: tok=%+v err=%v", tok3, err)
	}
}
