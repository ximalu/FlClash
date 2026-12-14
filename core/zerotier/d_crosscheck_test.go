//go:build cgo

package zerotier

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"core/logpipe"
)

// C3 交叉核验：D1–D7 的生产者输出必须与契约字段、同源统计、管线落盘一致。
// 只做断言，不改生产代码。字段名以 core/logpipe/FORMAT.md §6 与 CONTRACT.md §8 为准。

func jsonOf(line string) (map[string]any, bool) {
	i, j := strings.Index(line, "{"), strings.LastIndex(line, "}")
	if i < 0 || j <= i {
		return nil, false
	}
	var rec map[string]any
	if err := json.Unmarshal([]byte(line[i:j+1]), &rec); err != nil {
		return nil, false
	}
	return rec, true
}

func waitSink(t *testing.T, sinks map[logpipe.Stream]*memSink, s logpipe.Stream, substr string) string {
	t.Helper()
	deadline := time.Now().Add(2 * time.Second)
	for time.Now().Before(deadline) {
		if m := sinks[s]; m != nil {
			if txt := m.all(); strings.Contains(txt, substr) {
				return txt
			}
		}
		time.Sleep(5 * time.Millisecond)
	}
	if m := sinks[s]; m != nil {
		return m.all()
	}
	return ""
}

func requireKeys(t *testing.T, m map[string]any, keys []string) {
	t.Helper()
	for _, k := range keys {
		if _, ok := m[k]; !ok {
			t.Errorf("JSON key %q missing (present=%v)", k, mapKeys(m))
		}
	}
}

func mapKeys(m map[string]any) []string {
	out := make([]string, 0, len(m))
	for k := range m {
		out = append(out, k)
	}
	return out
}

// D1 交叉核验：聚合记录（d=1）与 detail 档逐条 ZT-SENDER 行必须对得上——
// fails == 逐条行数 + omitted；byErrno/top 合计 == fails（top 未截断时）；
// 超过 top-16 时用 endpointsOmitted 显式补账。
func TestD1AggregateMatchesDetailLines(t *testing.T) {
	run := func(t *testing.T, facts []sendErrFact) string {
		t.Helper()
		p, _, sinks := newTestPipe(t)
		ztLogMu.Lock()
		old := ztLogPipe
		ztLogPipe = p
		ztLogMu.Unlock()
		t.Cleanup(func() {
			ztLogMu.Lock()
			ztLogPipe = old
			ztLogMu.Unlock()
		})
		SetLogVerbosity(LogVerbosityDetail)
		t.Cleanup(func() { SetLogVerbosity(LogVerbosityBrief) })

		src := &fakeSource{facts: facts}
		lp := &logPoller{pipe: p, src: src, facts: make([]sendErrFact, 32),
			counters: func() (uint64, uint64) { return 0, 0 }}
		// 把聚合窗口起点放到 2 秒前，step 里的 Flush(time.Now()) 才会结算这一窗。
		lp.agg.Flush(time.Now().Add(-2 * time.Second))
		lp.step()
		waitSink(t, sinks, logpipe.Diag, `"d":1`)
		settle()
		if m := sinks[logpipe.Diag]; m != nil {
			return m.all()
		}
		return ""
	}

	findD1 := func(t *testing.T, txt string) map[string]any {
		t.Helper()
		for _, line := range strings.Split(txt, "\n") {
			if !strings.Contains(line, "[ZT-DIAG]") {
				continue
			}
			if rec, ok := jsonOf(line); ok && rec["d"] == float64(1) {
				return rec
			}
		}
		t.Fatalf("no d=1 record in diag stream:\n%s", txt)
		return nil
	}

	sumField := func(rec map[string]any, arrKey, numKey string) int {
		s := 0
		arr, _ := rec[arrKey].([]any)
		for _, it := range arr {
			m, _ := it.(map[string]any)
			if v, ok := m[numKey].(float64); ok {
				s += int(v)
			}
		}
		return s
	}

	// ① 小窗（≤ detailPerPoll）：逐条 3 行，无 omitted；聚合与逐条逐项一致。
	txt := run(t, []sendErrFact{
		{Seq: 1, FD: 10, Errno: 101, Family: 4, Port: 9993, Addr: "113.101.1.2"},
		{Seq: 2, FD: 10, Errno: 101, Family: 4, Port: 9993, Addr: "113.101.1.2"},
		{Seq: 3, FD: 10, Errno: 113, Family: 4, Port: 9993, Addr: "198.51.100.9"},
	})
	rec := findD1(t, txt)
	fails := int(rec["fails"].(float64))
	if fails != 3 || int(rec["missed"].(float64)) != 0 || int(rec["endpointsOmitted"].(float64)) != 0 {
		t.Fatalf("d=1 counters = %v", rec)
	}
	if by := sumField(rec, "byErrno", "n"); by != fails {
		t.Fatalf("sum(byErrno.n) = %d, fails = %d", by, fails)
	}
	if top := sumField(rec, "top", "n"); top != fails {
		t.Fatalf("sum(top.n) = %d, fails = %d", top, fails)
	}
	detailLines := 0
	for _, line := range strings.Split(txt, "\n") {
		if strings.Contains(line, "[ZT-SENDER]") && strings.Contains(line, "seq=") {
			detailLines++
		}
	}
	if detailLines != fails {
		t.Fatalf("detail ZT-SENDER lines = %d, want fails=%d\n%s", detailLines, fails, txt)
	}
	if strings.Contains(txt, "detail-omitted") {
		t.Fatalf("unexpected detail-omitted in small window:\n%s", txt)
	}

	// ② 超 detailPerPoll（8/轮）：逐条 8 行 + omitted 4 == fails 12。
	var facts []sendErrFact
	for i := 0; i < 12; i++ {
		facts = append(facts, sendErrFact{Seq: uint64(i + 1), FD: 11, Errno: 101, Family: 4, Port: 9993,
			Addr: fmt.Sprintf("10.0.0.%d", i+1)})
	}
	txt = run(t, facts)
	rec = findD1(t, txt)
	fails = int(rec["fails"].(float64))
	detailLines = 0
	for _, line := range strings.Split(txt, "\n") {
		if strings.Contains(line, "[ZT-SENDER]") && strings.Contains(line, "seq=") {
			detailLines++
		}
	}
	if fails != 12 || detailLines != 8 {
		t.Fatalf("fails=%d detailLines=%d, want 12/8\n%s", fails, detailLines, txt)
	}
	if !strings.Contains(txt, "detail-omitted count=4 cap=8/poll") {
		t.Fatalf("detail-omitted line missing/wrong:\n%s", txt)
	}
	if detailLines+4 != fails {
		t.Fatalf("detail lines + omitted = %d, want fails=%d", detailLines+4, fails)
	}
	if top := sumField(rec, "top", "n"); top != fails {
		t.Fatalf("sum(top.n) = %d, fails = %d", top, fails)
	}
}

// D2 交叉核验：d=2 记录顶层与嵌套键必须与 FORMAT §6.1 一致。
func TestD2DigestJSONKeysMatchContract(t *testing.T) {
	now := time.Date(2026, 12, 12, 2, 3, 4, 0, time.UTC)
	nowMs := now.UnixMilli()
	snap := PeerSnapshot{Known: true, Peers: []PeerStatus{
		leafStatus("aaaa111111", nowMs-200_000,
			PathStatus{Addr: "113.101.1.2", Port: 9993, Family: 4, Preferred: true,
				LastReceiveAtMs: nowMs - 200_000, LastSendAtMs: nowMs - 3_000},
			PathStatus{Addr: "198.51.100.9", Port: 9993, Family: 4}),
	}}
	b, err := BuildPeerDigest(snap, nowMs).JSON(now, "peer-digest")
	if err != nil {
		t.Fatalf("JSON: %v", err)
	}
	var rec map[string]any
	if err := json.Unmarshal(b, &rec); err != nil {
		t.Fatalf("unmarshal: %v (%s)", err, b)
	}
	requireKeys(t, rec, []string{"t", "reason", "d", "known", "peers"})
	if rec["d"] != float64(2) || rec["reason"] != "peer-digest" {
		t.Fatalf("envelope = %v", rec)
	}
	peers, ok := rec["peers"].([]any)
	if !ok || len(peers) != 1 {
		t.Fatalf("peers = %v", rec["peers"])
	}
	p := peers[0].(map[string]any)
	requireKeys(t, p, []string{"addr", "paths", "pref", "rxS", "prefPath", "pathsOmitted"})
	pp, ok := p["prefPath"].(map[string]any)
	if !ok {
		t.Fatalf("prefPath = %v", p["prefPath"])
	}
	requireKeys(t, pp, []string{"addr", "port", "fam", "rxS", "txS"})
}

// D3 交叉核验：诊断快照 metrics 段必须恰好是 18 个 verb 键 + nodeGen/socketGen。
func TestD3MetricsKeysMatchContract(t *testing.T) {
	e := &Engine{}
	m := e.metricsSnapshot()
	want := []string{
		"frame_in", "ext_frame_in", "frame_out", "ext_frame_out",
		"ok_in", "ok_out", "echo_in", "echo_out",
		"hello_in", "hello_out", "error_in", "error_out",
		"ack_in", "ack_out", "push_direct_paths_in",
		"rendezvous_in", "whois_in", "multicast_like_in",
		"nodeGen", "socketGen",
	}
	requireKeys(t, m, want)
	if len(m) != len(want) {
		t.Fatalf("metrics keys = %d, want %d: %v", len(m), len(want), mapKeys(m))
	}
}

// D4 交叉核验：窗口总数 == 各对端之和；top-8 截断用 peersOmitted 显式补账；JSON 键齐全。
func TestD4WindowTotalsMatchTop(t *testing.T) {
	now := time.Date(2026, 12, 12, 2, 3, 4, 0, time.UTC)
	var samples []PeerFrameSample
	var wantTx, wantRx uint64
	for i := 0; i < 10; i++ {
		s := PeerFrameSample{Addr: fmt.Sprintf("192.168.196.%d", i+10), Tx: uint64(i + 1), Rx: uint64(2 * (i + 1))}
		wantTx += s.Tx
		wantRx += s.Rx
		samples = append(samples, s)
	}
	w := BuildPeerFrameWindow(samples, 10*time.Second, 5)
	if w.Tx != wantTx || w.Rx != wantRx {
		t.Fatalf("window totals = (%d,%d), want (%d,%d)", w.Tx, w.Rx, wantTx, wantRx)
	}
	if w.Peers != 10 || len(w.Top) != 8 || w.PeersOmitted != 2 || w.Dropped != 5 {
		t.Fatalf("window shape = %+v (len(top)=%d)", w, len(w.Top))
	}
	var topTx, topRx uint64
	for _, s := range w.Top {
		if s.Tx+s.Rx == 0 {
			t.Fatalf("zero sample in top: %+v", s)
		}
		topTx += s.Tx
		topRx += s.Rx
	}
	if topTx >= wantTx || topRx >= wantRx {
		t.Fatalf("top sums (%d,%d) must be < totals (%d,%d) when peers omitted", topTx, topRx, wantTx, wantRx)
	}
	b, err := w.JSON(now, "peer-frames")
	if err != nil {
		t.Fatalf("JSON: %v", err)
	}
	var rec map[string]any
	if err := json.Unmarshal(b, &rec); err != nil {
		t.Fatalf("unmarshal: %v (%s)", err, b)
	}
	requireKeys(t, rec, []string{"t", "reason", "d", "windowMs", "peers", "tx", "rx", "top", "peersOmitted", "dropped"})
	if rec["d"] != float64(4) || rec["reason"] != "peer-frames" {
		t.Fatalf("envelope = %v", rec)
	}
	top := rec["top"].([]any)
	requireKeys(t, top[0].(map[string]any), []string{"addr", "tx", "rx"})

	// 小窗（≤ topN）必须守恒：sum(top) == 总数，且无 omitted。
	w2 := BuildPeerFrameWindow([]PeerFrameSample{
		{Addr: "192.168.196.81", Tx: 120, Rx: 118},
		{Addr: "192.168.196.30", Tx: 20, Rx: 20},
	}, 10*time.Second, 0)
	var tx2, rx2 uint64
	for _, s := range w2.Top {
		tx2 += s.Tx
		rx2 += s.Rx
	}
	if w2.PeersOmitted != 0 || tx2 != w2.Tx || rx2 != w2.Rx {
		t.Fatalf("small window not conserved: %+v", w2)
	}
}

// D6 交叉核验：Kotlin 写进 app-diag 的 netSel 段必须原样透传到 AppDiag 流
// （不改键名、不重编码、不被 4 KB 截断），解析侧仍能按 JSON 读出。
func TestD6AppDiagNetSelPassesThrough(t *testing.T) {
	p, _, sinks := newTestPipe(t)
	ztLogMu.Lock()
	old := ztLogPipe
	ztLogPipe = p
	ztLogMu.Unlock()
	t.Cleanup(func() {
		ztLogMu.Lock()
		ztLogPipe = old
		ztLogMu.Unlock()
	})
	line := `{"t":"2026-12-12T12:16:00.000+08:00","kind":"diag","zt":{"net":"wifi(validated)","bindFailures":0,"lastBindErr":null,"netSel":{"known":2,"notLosing":1,"validated":1,"list":[{"id":"100","transports":["wifi"],"iface":"wlan0","validated":true,"losing":false,"score":0,"chosen":true},{"id":"101","transports":["cellular"],"iface":"rmnet_data0","validated":false,"losing":true,"score":2,"chosen":false}]}}}`
	if !EmitAppDiag([]byte(line)) {
		t.Fatal("EmitAppDiag returned false (pipeline should be open)")
	}
	txt := waitSink(t, sinks, logpipe.AppDiag, `"netSel"`)
	if !strings.Contains(txt, line) {
		t.Fatalf("app-diag payload was modified/truncated; want line verbatim:\nwant: %s\ngot:\n%s", line, txt)
	}
	if !strings.Contains(txt, "[APP]") {
		t.Fatalf("app-diag line missing [APP] tag:\n%s", txt)
	}
	found := false
	for _, l := range strings.Split(txt, "\n") {
		if !strings.Contains(l, "[APP]") {
			continue
		}
		if rec, ok := jsonOf(l); !ok {
			t.Fatalf("app-diag line is not valid JSON: %q", l)
		} else if _, ok := rec["zt"].(map[string]any); ok {
			found = true
		}
	}
	if !found {
		t.Fatalf("no parseable app-diag JSON with zt section:\n%s", txt)
	}
}

// D7 交叉核验：系统状态事件管线可用时进 zt-events 的 [SYS]（不写旧文件）；
// 管线不可用时退回旧 zt-events.log（起跑/关机等早期事件不丢）。
func TestD7SysEventPipelineAndOldFileFallback(t *testing.T) {
	p, _, sinks := newTestPipe(t)
	ztLogMu.Lock()
	old := ztLogPipe
	ztLogPipe = p
	ztLogMu.Unlock()
	t.Cleanup(func() {
		ztLogMu.Lock()
		ztLogPipe = old
		ztLogMu.Unlock()
	})
	home := t.TempDir()
	ztEventSetHome(home)
	t.Cleanup(func() { ztEventSetHome("") })

	NoteAppEvent("power doze=1")
	txt := waitSink(t, sinks, logpipe.Events, "power doze=1")
	if !strings.Contains(txt, "[SYS]") {
		t.Fatalf("system event should be tagged [SYS]:\n%s", txt)
	}
	oldPath := filepath.Join(home, "logs", ztEventFileName)
	if _, err := os.Stat(oldPath); !os.IsNotExist(err) {
		t.Fatalf("pipeline open but old zt-events.log was created (err=%v)", err)
	}

	// 管线关闭：退回旧文件。
	ztLogMu.Lock()
	ztLogPipe = nil
	ztLogMu.Unlock()
	NoteAppEvent("boot early-event")
	b, err := os.ReadFile(oldPath)
	if err != nil {
		t.Fatalf("fallback old file missing: %v", err)
	}
	if !strings.Contains(string(b), "boot early-event") {
		t.Fatalf("fallback old file does not contain the event: %q", string(b))
	}
}
