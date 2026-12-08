package zerotier

import "testing"

// 9.2 导出链的最小回归：字段个数是 ABI，链路断了（或核心库没重编）时这里会先失败。
func TestMetricsExportWired(t *testing.T) {
	vals := coreMetricValues()
	if len(vals) != 18 {
		t.Fatalf("coreMetricValues returned %d fields, want 18 (core lib missing the getter?)", len(vals))
	}
}
