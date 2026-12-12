package logarchive

import (
	"path/filepath"
	"testing"
	"time"
)

// 分卷文件名里的日期/半卷是**创建时的本地墙钟**（Layout.Location），
// 不是 UTC 日。审计 P0-1 的根因就是读取端按 UTC 解释它。
func TestLivePathUsesLocalWallClock(t *testing.T) {
	l := Layout{LiveDir: "/l", Location: time.FixedZone("cst", 8*3600)}
	cases := []struct {
		utc  time.Time
		want string
	}{
		// 本地 2026-12-12 23:50 = UTC 15:50 -> 仍是 12-12 的第二半
		{time.Date(2026, 12, 12, 15, 50, 0, 0, time.UTC), "zt-events-20261212-1.log"},
		// 本地 2026-12-13 00:10 = UTC 16:10 -> 已经跨到 12-13 的第一半
		{time.Date(2026, 12, 12, 16, 10, 0, 0, time.UTC), "zt-events-20261213-0.log"},
		// 本地 12-13 12:10 = UTC 04:10 -> 12-13 第二半
		{time.Date(2026, 12, 13, 4, 10, 0, 0, time.UTC), "zt-events-20261213-1.log"},
		// 本地 12-13 11:50 = UTC 03:50 -> 仍是第一半
		{time.Date(2026, 12, 13, 3, 50, 0, 0, time.UTC), "zt-events-20261213-0.log"},
	}
	for _, c := range cases {
		got := filepath.Base(LivePath(l, "zt-events", c.utc))
		if got != c.want {
			t.Fatalf("LivePath(%s UTC) = %s, want %s", c.utc, got, c.want)
		}
	}
}

// 显式 UTC 时按 UTC 切（Android 上“未推送偏移”的等价形态）。
func TestLivePathExplicitUTC(t *testing.T) {
	l := Layout{LiveDir: "/l", Location: time.UTC}
	got := filepath.Base(LivePath(l, "zt-events", time.Date(2026, 12, 12, 16, 10, 0, 0, time.UTC)))
	if got != "zt-events-20261212-1.log" {
		t.Fatalf("got %s", got)
	}
}

// Location=nil 时用的是 **time.Local**（进程时区），不是 UTC。
// 这一点必须钉死：生产路径总会传 logLocation()，但测试/工具若以为“默认 UTC”
// 就会在 +8 开发机上得到另一套文件名（本次审计发现的行为差异）。
func TestLivePathNilLocationUsesProcessLocal(t *testing.T) {
	l := Layout{LiveDir: "/l"}
	local := time.Date(2026, 12, 12, 16, 10, 0, 0, time.UTC).In(time.Local)
	half := "1"
	if local.Hour() < 12 {
		half = "0"
	}
	want := "zt-events-" + local.Format("20060102") + "-" + half + ".log"
	got := filepath.Base(LivePath(l, "zt-events", time.Date(2026, 12, 12, 16, 10, 0, 0, time.UTC)))
	if got != want {
		t.Fatalf("got %s, want %s (Local=%s)", got, want, time.Local)
	}
}
