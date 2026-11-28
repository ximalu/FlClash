//go:build cgo

package zerotier

import (
	"testing"
	"time"
)

// #34：zt-events.log 行首时间必须带显式时区偏移，否则同一份导出里
// UI 段（本地时间）与文件段（Go 进程 UTC）无法区分。
func TestZtEventLineCarriesTimezoneOffset(t *testing.T) {
	cases := []struct {
		name string
		now  time.Time
		want string
	}{
		{
			name: "utc renders Z",
			now:  time.Date(2026, 11, 27, 12, 15, 3, 0, time.UTC),
			want: "2026-11-27 12:15:03Z [warn] node restarted (x)\n",
		},
		{
			name: "fixed east offset is explicit",
			now:  time.Date(2026, 11, 27, 20, 15, 3, 0, time.FixedZone("CST", 8*3600)),
			want: "2026-11-27 20:15:03+08:00 [warn] node restarted (x)\n",
		},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got := ztEventLine(tc.now, "warn", "node restarted (x)")
			if got != tc.want {
				t.Fatalf("ztEventLine = %q, want %q", got, tc.want)
			}
		})
	}
}
