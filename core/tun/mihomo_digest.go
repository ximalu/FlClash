//go:build android && cgo

package tun

import (
	"sync"
	"sync/atomic"
	"time"

	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

// D5：mihomo 侧摘要（5 min 一行）。纯逻辑见 mihomo_digest_pure.go。
//
// 数据来源分两层，语义不同，不混在一起用：
//   - 连接数 / 累计流量 / 内存：mihomo 自己的 statistic 包，真值。
//   - dial 失败 / DNS 失败：**从 mihomo 日志行里分类计数**（mihomo 没有
//     暴露失败计数器），只作为「有没有在失败」的提示，不是权威计数。

// mihomoErrTotal 是两个从日志行里数出来的累计值。
var mihomoErrTotal struct {
	dial atomic.Uint64
	dns  atomic.Uint64
}

var mihomoWatchOnce sync.Once

// startMihomoErrWatch 订阅 mihomo 日志并只做分类计数。幂等、单例。
//
// 为什么可以常驻订阅：log.Warnln 经由 observable 广播，多一个订阅者只是多一个
// reader；这里只做两次字符串包含，不阻塞日志主路径。
func startMihomoErrWatch() {
	mihomoWatchOnce.Do(func() {
		sub := log.Subscribe()
		go func() {
			for ev := range sub {
				if isDial, isDNS := classifyMihomoLogLine(ev.Payload); isDial {
					mihomoErrTotal.dial.Add(1)
					if isDNS {
						mihomoErrTotal.dns.Add(1)
					}
				}
			}
		}()
	})
}

// collectMihomoDigest 读一次 mihomo 状态并算出本窗口的两个失败计数增量。
func collectMihomoDigest(window time.Duration, prevDial, prevDNS uint64, now time.Time) (MihomoDigest, uint64, uint64) {
	dial := mihomoErrTotal.dial.Load()
	dns := mihomoErrTotal.dns.Load()
	d := buildMihomoDigest(statistic.DefaultManager.Snapshot(), window, dial-prevDial, dns-prevDNS, now)
	return d, dial, dns
}
