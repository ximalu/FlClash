package zerotier

import (
	"encoding/json"
	"strings"
	"testing"
	"time"
)

func countPreferred(paths []PathStatus) int {
	n := 0
	for _, p := range paths {
		if p.Preferred {
			n++
		}
	}
	return n
}

func leafStatus(addr string, lastRxMs int64, paths ...PathStatus) PeerStatus {
	return PeerStatus{
		Address:         addr,
		Role:            "LEAF",
		PathCount:       len(paths),
		PreferredPaths:  countPreferred(paths),
		LastReceiveAtMs: lastRxMs,
		Paths:           paths,
	}
}

// D2 的验收点：一行里能读出 preferred 路径的端点与它自己的年龄。
func TestPeerDigestPreferredEndpointAndAge(t *testing.T) {
	now := int64(1_700_000_000_000)
	snap := PeerSnapshot{Known: true, Peers: []PeerStatus{
		leafStatus("aaaa111111", now-200_000,
			PathStatus{Addr: "113.101.5.5", Port: 9993, Family: 4, LastReceiveAtMs: now - 500_000, LastSendAtMs: now - 20_000},
			PathStatus{Addr: "113.101.1.2", Port: 9993, Family: 4, Preferred: true, LastReceiveAtMs: now - 200_000, LastSendAtMs: now - 3_000},
			PathStatus{Addr: "198.51.100.9", Port: 9993, Family: 4},
		),
	}}
	d := BuildPeerDigest(snap, now)
	want := "aaaa111111(paths=3,pref=1,rx=200s,prefAddr=113.101.1.2:9993,prefRx=200s,prefTx=3s)"
	if got := d.Text(); got != want {
		t.Fatalf("Text() = %q, want %q", got, want)
	}
	if d.Peers[0].PrefPath == nil || d.Peers[0].PrefPath.Endpoint() != "113.101.1.2:9993" {
		t.Fatalf("PrefPath = %+v", d.Peers[0].PrefPath)
	}
	// 3 条路径，只导出 preferred 1 条，剩余 2 条必须显式计数，不能静默丢弃。
	if d.Peers[0].Omitted != 2 {
		t.Fatalf("Omitted = %d, want 2", d.Peers[0].Omitted)
	}
}

// core 说有 preferred，但路径明细里找不到（被 MAX_PATHS_PER_PEER 截断）：
// 必须写 prefAddr=-，不能当成「没有 preferred」。
func TestPeerDigestPrefWithoutDetail(t *testing.T) {
	now := int64(1_700_000_000_000)
	p := leafStatus("bbbb222222", now-1_000,
		PathStatus{Addr: "10.0.0.1", Port: 9993, Family: 4, LastReceiveAtMs: now - 1_000},
	)
	p.PreferredPaths = 2 // core 报告 2 条 preferred，明细里一条都没标
	d := BuildPeerDigest(PeerSnapshot{Known: true, Peers: []PeerStatus{p}}, now)
	if got := d.Text(); !strings.Contains(got, "prefAddr=-") {
		t.Fatalf("Text() = %q, want prefAddr=-", got)
	}
	if d.Peers[0].PrefPath != nil {
		t.Fatalf("PrefPath should be nil when detail is missing")
	}
	if d.Peers[0].Omitted != 1 {
		t.Fatalf("Omitted = %d, want 1 (path counted as not exported)", d.Peers[0].Omitted)
	}
}

// 断网后同一 peer 的年龄持续上升（证据：不是「一直没数据」而是「多久没数据」）。
func TestPeerDigestAgeAdvances(t *testing.T) {
	lastRx := int64(1_700_000_000_000) - 200_000
	snap := PeerSnapshot{Known: true, Peers: []PeerStatus{
		leafStatus("aaaa111111", lastRx, PathStatus{Addr: "113.101.1.2", Port: 9993, Family: 4, Preferred: true, LastReceiveAtMs: lastRx}),
	}}
	first := BuildPeerDigest(snap, int64(1_700_000_000_000))
	later := BuildPeerDigest(snap, int64(1_700_000_030_000))
	if first.Peers[0].RxS != 200 || later.Peers[0].RxS != 230 {
		t.Fatalf("rx ages = %d / %d, want 200 / 230", first.Peers[0].RxS, later.Peers[0].RxS)
	}
	if first.Peers[0].PrefPath.RxS != 200 || later.Peers[0].PrefPath.RxS != 230 {
		t.Fatalf("pref rx ages = %d / %d", first.Peers[0].PrefPath.RxS, later.Peers[0].PrefPath.RxS)
	}
}

func TestPeerDigestUnknownAndNoLeaf(t *testing.T) {
	if got := BuildPeerDigest(PeerSnapshot{}, 0).Text(); got != "unknown" {
		t.Fatalf("unknown snapshot Text() = %q", got)
	}
	// GLOBE 不是业务对端，过滤掉之后就是 noleaf。
	snap := PeerSnapshot{Known: true, Peers: []PeerStatus{{Address: "8888888888", Role: "GLOBE"}}}
	d := BuildPeerDigest(snap, 1)
	if got := d.Text(); got != "noleaf" {
		t.Fatalf("Text() = %q, want noleaf", got)
	}
	if !d.Known {
		t.Fatal("Known must stay true when core answered")
	}
}

func TestPeerDigestNeverReceivedIsMinusOne(t *testing.T) {
	snap := PeerSnapshot{Known: true, Peers: []PeerStatus{
		leafStatus("cccc333333", 0,
			PathStatus{Addr: "113.101.1.3", Port: 9993, Family: 4, Preferred: true}),
	}}
	if got := BuildPeerDigest(snap, 1_700_000_000_000).Text(); !strings.Contains(got, "rx=-1s,prefAddr=113.101.1.3:9993,prefRx=-1s,prefTx=-1s") {
		t.Fatalf("Text() = %q, want -1s ages", got)
	}
}

func TestPeerDigestIPv6EndpointBracketed(t *testing.T) {
	p := PeerDigestPath{Addr: "fd00::1", Port: 9993, Family: 6}
	if got := p.Endpoint(); got != "[fd00::1]:9993" {
		t.Fatalf("Endpoint() = %q", got)
	}
}

// 多个 preferred 时取收包最新的；快照顺序不同不能改变结果（否则「结构变化」会误触发）。
func TestPeerDigestStableAcrossSnapshotOrder(t *testing.T) {
	now := int64(1_700_000_000_000)
	newer := PathStatus{Addr: "113.101.9.9", Port: 9993, Family: 4, Preferred: true, LastReceiveAtMs: now - 10_000}
	older := PathStatus{Addr: "113.101.1.1", Port: 9993, Family: 4, Preferred: true, LastReceiveAtMs: now - 300_000}
	a := BuildPeerDigest(PeerSnapshot{Known: true, Peers: []PeerStatus{leafStatus("dddd", now-10_000, newer, older)}}, now)
	b := BuildPeerDigest(PeerSnapshot{Known: true, Peers: []PeerStatus{leafStatus("dddd", now-10_000, older, newer)}}, now)
	if a.Text() != b.Text() {
		t.Fatalf("order changed result: %q vs %q", a.Text(), b.Text())
	}
	if a.Peers[0].PrefPath.Addr != "113.101.9.9" {
		t.Fatalf("picked %q, want the freshest preferred path", a.Peers[0].PrefPath.Addr)
	}
}

func TestPeerDigestPeersSortedByAddress(t *testing.T) {
	now := int64(1_700_000_000_000)
	snap := PeerSnapshot{Known: true, Peers: []PeerStatus{
		leafStatus("ffff", now-1_000),
		leafStatus("1111", now-1_000),
	}}
	d := BuildPeerDigest(snap, now)
	if d.Peers[0].Address != "1111" || d.Peers[1].Address != "ffff" {
		t.Fatalf("peers not sorted: %q %q", d.Peers[0].Address, d.Peers[1].Address)
	}
}

// zt-diag 的 D2 记录：单行 JSON、可解析、字段语义与文本一致。
func TestPeerDigestJSON(t *testing.T) {
	now := time.Date(2026, 12, 12, 2, 3, 4, 567_000_000, time.UTC)
	nowMs := now.UnixMilli()
	snap := PeerSnapshot{Known: true, Peers: []PeerStatus{
		leafStatus("aaaa111111", nowMs-200_000,
			PathStatus{Addr: "113.101.1.2", Port: 9993, Family: 4, Preferred: true, LastReceiveAtMs: nowMs - 200_000, LastSendAtMs: nowMs - 3_000},
			PathStatus{Addr: "198.51.100.9", Port: 9993, Family: 4}),
	}}
	b, err := BuildPeerDigest(snap, nowMs).JSON(now, "peer-digest")
	if err != nil {
		t.Fatalf("JSON: %v", err)
	}
	if strings.Contains(string(b), "\n") {
		t.Fatal("JSON must be a single line")
	}
	var rec struct {
		T      string `json:"t"`
		Reason string `json:"reason"`
		D      int    `json:"d"`
		Known  bool   `json:"known"`
		Peers  []struct {
			Addr     string `json:"addr"`
			Paths    int    `json:"paths"`
			Pref     int    `json:"pref"`
			RxS      int64  `json:"rxS"`
			Omitted  int    `json:"pathsOmitted"`
			PrefPath *struct {
				Addr string `json:"addr"`
				Port uint16 `json:"port"`
				Fam  int    `json:"fam"`
				RxS  int64  `json:"rxS"`
				TxS  int64  `json:"txS"`
			} `json:"prefPath"`
		} `json:"peers"`
	}
	if err := json.Unmarshal(b, &rec); err != nil {
		t.Fatalf("unmarshal: %v (%s)", err, b)
	}
	if rec.T != "2026-12-12T02:03:04.567Z" || rec.Reason != "peer-digest" || rec.D != 2 || !rec.Known {
		t.Fatalf("envelope = %+v", rec)
	}
	if len(rec.Peers) != 1 {
		t.Fatalf("peers = %d", len(rec.Peers))
	}
	p := rec.Peers[0]
	if p.Addr != "aaaa111111" || p.Paths != 2 || p.Pref != 1 || p.RxS != 200 || p.Omitted != 1 {
		t.Fatalf("peer = %+v", p)
	}
	if p.PrefPath == nil || p.PrefPath.Addr != "113.101.1.2" || p.PrefPath.Port != 9993 || p.PrefPath.Fam != 4 || p.PrefPath.RxS != 200 || p.PrefPath.TxS != 3 {
		t.Fatalf("prefPath = %+v", p.PrefPath)
	}
}

// 没有任何对端时 peers 必须是 []（不是 null）：消费端不必再区分两种空。
func TestPeerDigestJSONEmptyPeersIsArray(t *testing.T) {
	b, err := BuildPeerDigest(PeerSnapshot{Known: true}, 0).JSON(time.Unix(0, 0), "peer-digest")
	if err != nil {
		t.Fatalf("JSON: %v", err)
	}
	if !strings.Contains(string(b), "\"peers\":[]") {
		t.Fatalf("empty peers should marshal as []: %s", b)
	}
}

// 节奏：首拍立即输出；结构不变时 10 s 一次；结构变化在 1 s 下限后立即输出。
func TestPeerDigestGateCadence(t *testing.T) {
	var g PeerDigestGate
	t0 := time.Unix(1_700_000_000, 0)
	if !g.Should(t0, "a") {
		t.Fatal("first call must emit")
	}
	if g.Should(t0.Add(1*time.Second), "a") {
		t.Fatal("same signature 1 s later must not emit")
	}
	if g.Should(t0.Add(9*time.Second), "a") {
		t.Fatal("same signature 9 s later must not emit")
	}
	if !g.Should(t0.Add(10*time.Second), "a") {
		t.Fatal("10 s heartbeat must emit")
	}
	if g.Should(t0.Add(10*time.Second+500*time.Millisecond), "b") {
		t.Fatal("change inside the 1 s floor must be deferred")
	}
	if !g.Should(t0.Add(12*time.Second), "b") {
		t.Fatal("change after the floor must emit")
	}
}
