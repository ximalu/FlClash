//go:build linux && !android && cgo

package zerotier

import (
	"errors"
	"strings"
	"sync"
	"testing"
)

// 集成：StartEngine 在 RUNNING 时再次调用 → 幂等返回同一个 Engine（并记一
// 条 engine reused 日志）；此时它的 Frames() 消费权仍只归第一个持有者，第二
// 个 flowRouter 拿不到 token；release 之后才能交接。
func TestStartEngineReuseKeepsSingleFramesConsumer(t *testing.T) {
	var mu sync.Mutex
	var logs []string
	old := Logger
	Logger = func(level, format string, args ...any) {
		mu.Lock()
		logs = append(logs, format)
		mu.Unlock()
	}
	defer func() { Logger = old }()

	home := t.TempDir()
	cfg := testConfig(pickFreePort(t))
	e1, err := StartEngine(cfg, nil, home)
	if err != nil {
		t.Fatalf("start: %v", err)
	}
	defer e1.Stop()

	tok, err := e1.ClaimFrames("flow-router gen=1")
	if err != nil {
		t.Fatalf("claim: %v", err)
	}
	e2, err := StartEngine(cfg, nil, home)
	if err != nil || e2 != e1 {
		t.Fatalf("second StartEngine: e=%p err=%v want same as %p", e2, err, e1)
	}
	if _, err := e2.ClaimFrames("flow-router gen=2"); !errors.Is(err, ErrFramesConsumerBusy) {
		t.Fatalf("second consumer on reused engine: err=%v", err)
	}
	mu.Lock()
	found := false
	for _, l := range logs {
		if strings.Contains(l, "engine reused") {
			found = true
		}
	}
	mu.Unlock()
	if !found {
		t.Fatal("no [engine reused] log line captured")
	}
	e2.ReleaseFrames(tok)
	if tok2, err := e2.ClaimFrames("flow-router gen=2"); err != nil || !tok2.Valid() {
		t.Fatalf("claim after release: %v", err)
	}
}
