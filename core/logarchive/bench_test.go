package logarchive

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

// BenchmarkBuildDay3MB 模拟一天约 3 MB 的分卷，测 00:05 那次组包的代价。
func BenchmarkBuildDay3MB(b *testing.B) {
	l := Layout{
		LiveDir:    filepath.Join(b.TempDir(), "live"),
		ArchiveDir: filepath.Join(b.TempDir(), "archive"),
		Location:   time.UTC,
	}
	line := "2026-12-07 01:00:00 [info] " + strings.Repeat("x", 100) + "\n"
	const perSeg = 3000 // 3000 行 × ~126 B ≈ 378 KB；4 流 × 2 分卷 ≈ 3 MB
	for _, stream := range []string{"zt-events", "zt-datapath", "zt-diag", "app-diag"} {
		for _, h := range []int{1, 13} {
			p := LivePath(l, stream, time.Date(2026, 12, 7, h, 0, 0, 0, time.UTC))
			if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
				b.Fatal(err)
			}
			if err := os.WriteFile(p, []byte(strings.Repeat(line, perSeg)), 0o644); err != nil {
				b.Fatal(err)
			}
		}
	}
	h := Header{AppVersion: "0.9.44", PackageName: "com.flclashtier", LogFormat: 3, Verbosity: "brief"}
	day := time.Date(2026, 12, 7, 23, 0, 0, 0, time.UTC)

	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		if _, err := BuildDay(l, day, h, day, true); err != nil {
			b.Fatal(err)
		}
	}
	b.StopTimer()
	if st, err := os.Stat(ArchivePath(l, day)); err == nil {
		b.ReportMetric(float64(st.Size())/1024, "KB_gz")
	}
}
