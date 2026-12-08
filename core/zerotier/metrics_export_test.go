package zerotier

import (
	"encoding/json"
	"strings"
	"testing"
)

// 9.2 导出链的最小回归：字段个数是 ABI，链路断了（或核心库没重编）时这里会先失败。
func TestMetricsExportWired(t *testing.T) {
	vals := coreMetricValues()
	if len(vals) != 18 {
		t.Fatalf("coreMetricValues returned %d fields, want 18 (core lib missing the getter?)", len(vals))
	}
}

// PeerStatus 的 paths 字段必须带原始证据与 age 语义（rxAgeMs/txAgeMs 为 -1 表示“从未”），
// 且 pathsOmitted 非 0 时必须出现在 JSON 里。
func TestPeerPathsJSONShape(t *testing.T) {
	p := PeerStatus{
		Address:      "abed79e20a",
		PathCount:    2,
		PathsOmitted: 1,
		Paths: []PathStatus{{
			Addr: "2409:895a::1", Port: 9994, Family: 6, Scope: 2,
			Preferred: true, LocalSocket: 0, LocalPort: 9994,
			LastSendAtMs: 0, LastReceiveAtMs: 0, TxAgeMs: -1, RxAgeMs: -1,
		}},
	}
	b, err := json.Marshal(p)
	if err != nil {
		t.Fatal(err)
	}
	s := string(b)
	for _, want := range []string{"\"pathsOmitted\":1", "\"rxAgeMs\":-1", "\"preferred\":true", "\"localPort\":9994"} {
		if !strings.Contains(s, want) {
			t.Fatalf("json %s missing %s", s, want)
		}
	}
}
