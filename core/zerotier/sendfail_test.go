package zerotier

import (
	"encoding/json"
	"fmt"
	"strings"
	"testing"
	"time"
)

func failFact(addr string, port uint16, fam uint8, errno int32) sendErrFact {
	return sendErrFact{Addr: addr, Port: port, Family: fam, Errno: errno}
}

// 1 s 窗口：不足 1 s 不结算，到点结算一次，结算后清空。
func TestSendFailAggWindow(t *testing.T) {
	var a SendFailAgg
	t0 := time.Unix(1_700_000_000, 0)
	if _, ok := a.Flush(t0); ok {
		t.Fatal("first flush only establishes the window")
	}
	a.Add(failFact("113.101.1.2", 9993, 4, 101))
	a.Add(failFact("113.101.1.2", 9993, 4, 101))
	if _, ok := a.Flush(t0.Add(500 * time.Millisecond)); ok {
		t.Fatal("must not flush inside 1 s")
	}
	s, ok := a.Flush(t0.Add(time.Second))
	if !ok {
		t.Fatal("must flush at 1 s")
	}
	if s.Fails != 2 || s.WindowMs != 1000 {
		t.Fatalf("summary = %+v", s)
	}
	if len(s.Top) != 1 || s.Top[0].EP != "113.101.1.2:9993" || s.Top[0].N != 2 || s.Top[0].Fam != 4 {
		t.Fatalf("top = %+v", s.Top)
	}
	if len(s.ByErrno) != 1 || s.ByErrno[0].Name != "ENETUNREACH" || s.ByErrno[0].N != 2 {
		t.Fatalf("byErrno = %+v", s.ByErrno)
	}
	// 结算后窗口清空：再过一个空窗不得输出。
	if _, ok := a.Flush(t0.Add(2 * time.Second)); ok {
		t.Fatal("empty window must stay silent")
	}
}

// 没失败就一行不写（常态运行零开销）。
func TestSendFailAggSilentWhenClean(t *testing.T) {
	var a SendFailAgg
	t0 := time.Unix(1_700_000_000, 0)
	a.Flush(t0)
	for i := 1; i <= 5; i++ {
		if s, ok := a.Flush(t0.Add(time.Duration(i) * time.Second)); ok {
			t.Fatalf("clean window %d emitted %+v", i, s)
		}
	}
}

// 只有环溢出也要落盘：那是「有失败但没取到」的真事实。
func TestSendFailAggMissedOnly(t *testing.T) {
	var a SendFailAgg
	t0 := time.Unix(1_700_000_000, 0)
	a.Flush(t0)
	a.AddMissed(7)
	s, ok := a.Flush(t0.Add(time.Second))
	if !ok {
		t.Fatal("missed-only window must be written")
	}
	if s.Fails != 0 || s.Missed != 7 {
		t.Fatalf("summary = %+v", s)
	}
}

// top-16 上限：超过的必须用 endpointsOmitted 显式计数，不能静默丢。
func TestSendFailAggTop16AndOmitted(t *testing.T) {
	var a SendFailAgg
	t0 := time.Unix(1_700_000_000, 0)
	a.Flush(t0)
	for i := 0; i < 20; i++ {
		a.Add(failFact(fmt.Sprintf("10.0.0.%d", i+1), 9993, 4, 113))
	}
	s, ok := a.Flush(t0.Add(time.Second))
	if !ok {
		t.Fatal("must flush")
	}
	if len(s.Top) != 16 {
		t.Fatalf("top = %d, want 16", len(s.Top))
	}
	if s.EndpointsOmitted != 4 {
		t.Fatalf("endpointsOmitted = %d, want 4", s.EndpointsOmitted)
	}
	// 同分时按端点**字符串**排序（10.0.0.10 排在 10.0.0.2 前）：只为输出稳定，
	// 不代表优劣；要按地址序需要额外解析，判读用不上。
	if s.Top[0].EP != "10.0.0.10:9993" {
		t.Fatalf("top[0] = %q", s.Top[0].EP)
	}
}

// IPv6 端点必须带方括号，否则读日志时分不清冒号归属。
func TestSendFailAggIPv6Endpoint(t *testing.T) {
	var a SendFailAgg
	t0 := time.Unix(1_700_000_000, 0)
	a.Flush(t0)
	a.Add(failFact("2408:8207::1", 9993, 6, 101))
	s, _ := a.Flush(t0.Add(time.Second))
	if len(s.Top) != 1 || s.Top[0].EP != "[2408:8207::1]:9993" || s.Top[0].Fam != 6 {
		t.Fatalf("top = %+v", s.Top)
	}
}

// zt-diag 的 D1 记录：单行、JSON 可解析、字段平铺（不是 data 嵌套）。
func TestSendFailJSON(t *testing.T) {
	now := time.Date(2026, 12, 12, 3, 4, 5, 0, time.UTC)
	s := SendFailSummary{
		WindowMs: 1000,
		Fails:    9,
		Missed:   2,
		ByErrno:  []SendFailErrnoCount{{Errno: 113, Name: "EHOSTUNREACH", N: 9}},
		Top:      []SendFailEndpoint{{EP: "113.101.1.2:9993", Fam: 4, Errno: 113, N: 9}},
	}
	b, err := s.JSON(now, "sendto-fail")
	if err != nil {
		t.Fatalf("JSON: %v", err)
	}
	if strings.Contains(string(b), "\n") {
		t.Fatal("must be one line")
	}
	var rec map[string]any
	if err := json.Unmarshal(b, &rec); err != nil {
		t.Fatalf("unmarshal: %v (%s)", err, b)
	}
	if rec["d"] != float64(1) || rec["reason"] != "sendto-fail" || rec["t"] != "2026-12-12T03:04:05.000Z" {
		t.Fatalf("envelope = %v", rec)
	}
	if rec["fails"] != float64(9) || rec["missed"] != float64(2) || rec["windowMs"] != float64(1000) {
		t.Fatalf("payload = %v", rec)
	}
	if _, nested := rec["data"]; nested {
		t.Fatal("payload must be flat, not nested under data")
	}
}

func TestErrnoName(t *testing.T) {
	cases := map[int]string{11: "EAGAIN", 101: "ENETUNREACH", 113: "EHOSTUNREACH", 97: "EAFNOSUPPORT", 4242: "errno4242"}
	for in, want := range cases {
		if got := errnoName(in); got != want {
			t.Fatalf("errnoName(%d) = %q, want %q", in, got, want)
		}
	}
}
