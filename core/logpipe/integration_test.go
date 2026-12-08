package logpipe

import (
	"compress/gzip"
	"io"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"core/logarchive"
	"core/logincident"
)

// 端到端：管线 → FileSink → 12h 分卷 → 日包 gzip。
// memSink 测不到的路径（文件名、换卷、覆盖时间、header）在这里暴露。
func TestPipelineToLiveFilesThenDayArchive(t *testing.T) {
	root := t.TempDir()
	layout := logarchive.Layout{
		LiveDir:    filepath.Join(root, "live"),
		ArchiveDir: filepath.Join(root, "archive"),
		Location:   time.UTC,
	}
	clk := newClock(time.Date(2026, 12, 8, 15, 0, 0, 0, time.UTC))
	p, err := New(Config{
		Layout:       layout,
		RunID:        3,
		BootID:       "deadbeef",
		Now:          clk.Now,
		Mono:         clk.Now,
		CloseTimeout: 2 * time.Second,
		Incident:     logincident.Config{MinFailures: 3, MinDuration: time.Second},
	})
	if err != nil {
		t.Fatal(err)
	}

	p.Event(Datapath, "DP", "frames=%d", 10)
	clk.Add(500 * time.Millisecond)
	p.ObserveSendFailure(logincident.ErrnoENETUNREACH)
	clk.Add(600 * time.Millisecond)
	p.ObserveSendFailure(logincident.ErrnoENETUNREACH)
	clk.Add(600 * time.Millisecond)
	p.ObserveSendFailure(logincident.ErrnoENETUNREACH) // 2.1 s / 3 次 → 开段
	if err := p.Close("test"); err != nil {
		t.Fatalf("Close: %v", err)
	}

	day := time.Date(2026, 12, 8, 0, 0, 0, 0, time.UTC)
	segs, err := logarchive.DaySegments(layout, day)
	if err != nil {
		t.Fatal(err)
	}
	if len(segs) < 2 {
		t.Fatalf("segments = %+v, want at least events + datapath", segs)
	}
	var eventsPath string
	for _, s := range segs {
		if strings.Contains(s.Path, "zt-events") {
			eventsPath = s.Path
		}
	}
	if eventsPath == "" {
		t.Fatalf("no zt-events segment in %+v", segs)
	}
	raw, err := os.ReadFile(eventsPath)
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(raw), "[ZT-INC] open id=1 reason=SEND_FAILURE") {
		t.Fatalf("events segment wrong:\n%s", raw)
	}

	// 日包必须能含盖这天的两个流，且 header 可被取件端识别。
	r, err := logarchive.BuildDay(layout, day.Add(23*time.Hour),
		logarchive.Header{PackageName: "com.flclashtier", LogFormat: 3, Verbosity: "brief", RunID: 3},
		day.Add(24*time.Hour), false)
	if err != nil {
		t.Fatal(err)
	}
	if !r.Created {
		t.Fatalf("BuildDay = %+v", r)
	}
	f, err := os.Open(logarchive.ArchivePath(layout, day))
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()
	zr, err := gzip.NewReader(f)
	if err != nil {
		t.Fatal(err)
	}
	body, err := io.ReadAll(zr)
	if err != nil {
		t.Fatal(err)
	}
	txt := string(body)
	for _, want := range []string{
		"exportTrigger: archive",
		"archiveDate: 2026-12-08",
		"===== zt-events.log =====",
		"===== zt-datapath.log =====",
		"[ZT-INC] open id=1",
		"[DP] frames=10",
	} {
		if !strings.Contains(txt, want) {
			t.Fatalf("archive missing %q\n---\n%s", want, txt)
		}
	}
}
