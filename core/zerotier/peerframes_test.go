package zerotier

import (
	"encoding/json"
	"fmt"
	"testing"
	"time"
)

func sample(addr string, tx, rx uint64) PeerFrameSample {
	return PeerFrameSample{Addr: addr, Tx: tx, Rx: rx}
}

// 逐对端求差：只留本窗有活动的，新对端按累计值计。
func TestPeerFrameDeltas(t *testing.T) {
	prev := []PeerFrameSample{sample("192.168.196.30", 5, 4), sample("192.168.196.81", 100, 90)}
	cur := []PeerFrameSample{sample("192.168.196.30", 5, 4), sample("192.168.196.126", 3, 0), sample("192.168.196.81", 130, 128)}
	d := PeerFrameDeltas(prev, cur)
	if len(d) != 2 {
		t.Fatalf("deltas = %+v", d)
	}
	// cur 按地址排序传入，输出保持 cur 顺序
	if d[0].Addr != "192.168.196.126" || d[0].Tx != 3 || d[0].Rx != 0 {
		t.Fatalf("new peer delta = %+v", d[0])
	}
	if d[1].Addr != "192.168.196.81" || d[1].Tx != 30 || d[1].Rx != 38 {
		t.Fatalf("delta = %+v", d[1])
	}
}

// top-N：按活动量降序取，超出用 peersOmitted 计数；总数与 top 无关。
func TestBuildPeerFrameWindowTopN(t *testing.T) {
	deltas := make([]PeerFrameSample, 0, 10)
	for i := 0; i < 10; i++ {
		// 活动量递增：192.168.196.100+i
		deltas = append(deltas, PeerFrameSample{Addr: "peer-" + string(rune('a'+i)), Tx: uint64(i), Rx: 0})
	}
	w := BuildPeerFrameWindow(deltas, 10*time.Second, 2)
	if w.Peers != 10 {
		t.Fatalf("peers = %d", w.Peers)
	}
	if len(w.Top) != peerFrameTopN || w.PeersOmitted != 10-peerFrameTopN {
		t.Fatalf("top=%d omitted=%d", len(w.Top), w.PeersOmitted)
	}
	if w.Top[0].Tx != 9 {
		t.Fatalf("top[0] = %+v", w.Top[0])
	}
	if w.Tx != 45 || w.Dropped != 2 {
		t.Fatalf("totals = %+v", w)
	}
}

// zt-diag 的 D4 记录：单行、平铺、d=4。
func TestPeerFrameWindowJSON(t *testing.T) {
	now := time.Date(2026, 12, 12, 4, 5, 6, 0, time.UTC)
	w := BuildPeerFrameWindow([]PeerFrameSample{sample("192.168.196.81", 12, 11)}, 10*time.Second, 0)
	b, err := w.JSON(now, "peer-frames")
	if err != nil {
		t.Fatalf("JSON: %v", err)
	}
	var rec map[string]any
	if err := json.Unmarshal(b, &rec); err != nil {
		t.Fatalf("unmarshal: %v (%s)", err, b)
	}
	if rec["d"] != float64(4) || rec["reason"] != "peer-frames" || rec["windowMs"] != float64(10000) {
		t.Fatalf("envelope = %v", rec)
	}
	if rec["tx"] != float64(12) || rec["rx"] != float64(11) {
		t.Fatalf("payload = %v", rec)
	}
	top, ok := rec["top"].([]any)
	if !ok || len(top) != 1 {
		t.Fatalf("top = %v", rec["top"])
	}
}

// adapter 集成：出向按目的 IP、入向按源 IP 分对端计数。
func TestAdapterPeerFramesPerPeer(t *testing.T) {
	localMAC := uint64(0x0a0000000001)
	peerMAC := uint64(0x123456789abc)
	otherMAC := uint64(0x00000000beef)
	fs := newFakeSender(localMAC, []AssignedAddr{{Addr: mustAddr("192.168.196.88"), Bits: 24}},
		[]Route{{Prefix: mustPrefix("192.168.196.0/24")}})
	a := NewAdapter(fs)
	a.SetTUNAddress(mustAddr("172.19.0.1"))
	a.arp.Learn(mustAddr("192.168.196.81"), peerMAC)
	a.arp.Learn(mustAddr("192.168.196.30"), otherMAC)

	for i := 0; i < 2; i++ {
		if err := a.SendIP(mustAddr("192.168.196.81"), fakeIPv4Ping("172.19.0.1", "192.168.196.81")); err != nil {
			t.Fatal(err)
		}
	}
	if err := a.SendIP(mustAddr("192.168.196.30"), fakeIPv4Ping("172.19.0.1", "192.168.196.30")); err != nil {
		t.Fatal(err)
	}
	// 入向：i3 回一包（目标是我们自己的 ZT 地址 → 会走 DNAT 分支）。
	a.HandleFrame(Frame{Nwid: fs.snap.Nwid, SrcMAC: peerMAC, DstMAC: localMAC, EtherType: EtherTypeIPv4,
		Data: fakeIPv4Ping("192.168.196.81", "192.168.196.88")})

	totals := a.PeerFrameTotals()
	if len(totals) != 2 {
		t.Fatalf("totals = %+v", totals)
	}
	byAddr := map[string]PeerFrameSample{}
	for _, s := range totals {
		byAddr[s.Addr] = s
	}
	if got := byAddr["192.168.196.81"]; got.Tx != 2 || got.Rx != 1 {
		t.Fatalf("i3 frames = %+v, want tx=2 rx=1", got)
	}
	if got := byAddr["192.168.196.30"]; got.Tx != 1 || got.Rx != 0 {
		t.Fatalf("30U frames = %+v, want tx=1 rx=0", got)
	}
}

// 表满时不再新建条目，但计数要进 dropped（不能静默丢）。
func TestAdapterPeerFramesTableCap(t *testing.T) {
	a := &Adapter{}
	for i := 0; i < peerFrameMaxPeers+5; i++ {
		a.notePeer(mustAddr(fmt.Sprintf("192.168.196.%d", 100+i)), true)
	}
	if got := len(a.PeerFrameTotals()); got > peerFrameMaxPeers+1 {
		t.Fatalf("table grew to %d (cap %d)", got, peerFrameMaxPeers)
	}
	if a.PeerFrameDropped() == 0 {
		t.Fatal("overflowing peers must be counted in dropped")
	}
}
