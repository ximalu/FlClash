package archive

import (
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"testing"
	"time"
)

// 与 lib/views/logs.dart 的 _buildExportHeader 逐字对齐的回归测试（#95）。
// 任何一边改格式，这个测试都必须同步改 —— 这是"格式不漂移"的闸门。
func TestBuildTextHeaderAndSections(t *testing.T) {
	home := t.TempDir()
	logs := filepath.Join(home, "logs")
	if err := os.MkdirAll(logs, 0o700); err != nil {
		t.Fatal(err)
	}
	evText := "2026-12-07 23:08:02Z [info] hello\n2026-12-08 04:24:57Z [info] bye\n"
	mustWrite(t, filepath.Join(logs, "zt-events.log"), evText)
	diagText := `{"t":"2026-12-08T09:48:10.025+08:00"}` + "\n" + `{"t":"2026-12-08T12:24:33.932+08:00"}` + "\n"
	mustWrite(t, filepath.Join(logs, "app-diag.log"), diagText)

	text, auxCount, err := BuildText(Params{
		HomeDir:     home,
		Trigger:     "broadcast",
		AppVersion:  "0.9.44+2026120304",
		Platform:    "android AQ3A.250226.002",
		PackageName: "com.flclashtier",
	})
	if err != nil {
		t.Fatalf("BuildText: %v", err)
	}
	if auxCount != 2 {
		t.Fatalf("auxCount = %d, want 2", auxCount)
	}

	header := text[:strings.Index(text, "===== end of header =====")]
	for _, want := range []string{
		"===== FlClashTier log export =====\n",
		"appVersion: 0.9.44+2026120304\n",
		"packageName: com.flclashtier\n",
		"scope: zeroTier\n",
		"platform: android AQ3A.250226.002\n",
		"bufferEntries: 0\n",
		"auxCount: 2\n",
		"aux: zt-events.log bytes=" + strconv.Itoa(len(evText)) + " lines=2 first=2026-12-07 23:08:02Z last=2026-12-08 04:24:57Z\n",
		"aux: app-diag.log bytes=" + strconv.Itoa(len(diagText)) + " lines=2 first=2026-12-08T09:48:10.025+08:00 last=2026-12-08T12:24:33.932+08:00\n",
		"exportTrigger: broadcast\n",
	} {
		if !strings.Contains(header, want) {
			t.Errorf("header missing %q\n--- header ---\n%s", want, header)
		}
	}

	for _, want := range []string{
		"\n\n===== ZT events log =====\n2026-12-07 23:08:02Z [info] hello",
		"\n\n===== App/network diag snapshots =====\n",
	} {
		if !strings.Contains(text, want) {
			t.Errorf("body missing %q", want)
		}
	}
}

func TestBuildTextSkipsMissingAuxAndKeepsOrder(t *testing.T) {
	home := t.TempDir()
	if err := os.MkdirAll(filepath.Join(home, "logs"), 0o700); err != nil {
		t.Fatal(err)
	}
	mustWrite(t, filepath.Join(home, "logs", "zt-datapath.log"), "2026-12-08 01:00:00 [ZT] datapath wire rx=1\n")
	mustWrite(t, filepath.Join(home, "logs", "zt-events.log.1"), "2026-12-08 00:00:00Z [info] older\n")

	text, auxCount, err := BuildText(Params{HomeDir: home, Trigger: "manual"})
	if err != nil {
		t.Fatalf("BuildText: %v", err)
	}
	if auxCount != 2 {
		t.Fatalf("auxCount = %d, want 2", auxCount)
	}
	// zt-events.log.1 在常量表里排在 zt-datapath.log 之前 → 段顺序必须照表
	iEvents := strings.Index(text, "===== ZT events log (prev) =====")
	iData := strings.Index(text, "===== ZT datapath log =====")
	if iEvents < 0 || iData < 0 || iEvents > iData {
		t.Fatalf("section order wrong: events=%d datapath=%d", iEvents, iData)
	}
}

func TestCountLinesMatchesDartLineSplitter(t *testing.T) {
	cases := map[string]int{
		"":         0,
		"a":        1,
		"a\n":      1,
		"a\nb":     2,
		"a\nb\n":   2,
		"a\n\nb\n": 3,
	}
	for in, want := range cases {
		if got := CountLines(in); got != want {
			t.Errorf("CountLines(%q) = %d, want %d", in, got, want)
		}
	}
}

func TestScanRange(t *testing.T) {
	first, last := ScanRange("no ts here\n2026-12-08 01:00:00 [x] a\n2026-12-08 02:00:00 [x] b\n")
	if first != "2026-12-08 01:00:00" || last != "2026-12-08 02:00:00" {
		t.Errorf("ScanRange = (%q,%q)", first, last)
	}
	if f, l := ScanRange("nothing"); f != "-" || l != "-" {
		t.Errorf("empty ScanRange = (%q,%q)", f, l)
	}
}

func TestPackageNameDefaultsAndDev(t *testing.T) {
	if got := packageName(""); got != "com.flclashtier" {
		t.Errorf("default packageName = %q", got)
	}
	if got := packageName("com.flclashtier.dev"); got != "com.flclashtier.dev" {
		t.Errorf("dev packageName = %q", got)
	}
}

func TestRemoteNameFormat(t *testing.T) {
	got := RemoteName(mustTime(t, "2026-12-08T02:30:05+08:00"))
	if got != "FlClashTier_2026-12-08_0230.log.gz" {
		t.Errorf("RemoteName = %q", got)
	}
}

func TestNormalizeTrigger(t *testing.T) {
	for in, want := range map[string]string{"manual": "manual", "broadcast": "broadcast", "": "unknown", "x": "unknown"} {
		if got := normalizeTrigger(in); got != want {
			t.Errorf("normalizeTrigger(%q) = %q, want %q", in, got, want)
		}
	}
}

func TestLoadDAVConfig(t *testing.T) {
	home := t.TempDir()
	if _, err := LoadDAVConfig(home); err == nil {
		t.Fatal("expected error for missing dav.json")
	}
	mustWrite(t, filepath.Join(home, "dav.json"), `{"uri":"http://192.168.196.81:18081","user":"u","pass":"p"}`)
	cfg, err := LoadDAVConfig(home)
	if err != nil {
		t.Fatalf("LoadDAVConfig: %v", err)
	}
	if cfg.Root != "/FlClashTier" || cfg.LogsDir != "logs" {
		t.Errorf("defaults not applied: %+v", cfg)
	}
	if got := davURL(cfg, "/FlClashTier/logs/x.log.gz"); got != "http://192.168.196.81:18081/FlClashTier/logs/x.log.gz" {
		t.Errorf("davURL = %q", got)
	}
}

func TestUploadWithoutConfig(t *testing.T) {
	res := Upload(Params{HomeDir: t.TempDir(), Trigger: "broadcast"})
	if res.Ok || res.ErrorKind != "no-config" {
		t.Fatalf("want no-config failure, got %+v", res)
	}
}

func mustTime(t *testing.T, v string) time.Time {
	t.Helper()
	parsed, err := time.Parse(time.RFC3339, v)
	if err != nil {
		t.Fatalf("parse %q: %v", v, err)
	}
	return parsed
}

func mustWrite(t *testing.T, path, content string) {
	t.Helper()
	if err := os.WriteFile(path, []byte(content), 0o600); err != nil {
		t.Fatal(err)
	}
}
