package tun

import (
	"encoding/json"
	"strings"
	"time"

	"github.com/metacubex/mihomo/tunnel/statistic"
)

// D5 的纯逻辑层：分类器与记录组装。
//
// 单独成一个**不带构建标签**的文件：tun 包其余文件都是 `android && cgo`，
// 放在一起就没有任何能在 i3 上跑的单元测试（Android 二进制跑不了）。
// 这里只依赖 mihomo 的 statistic 包，linux 上也能编。
const (
	mihomoDigestGap    = 5 * time.Minute
	mihomoDigestReason = "mihomo"
)

// MihomoDigest 是一个 5 min 窗口的 D5 记录。
type MihomoDigest struct {
	WindowMs  int64  `json:"windowMs"`
	Conns     int    `json:"conns"`
	NewConns  int    `json:"newConns"`
	UpTotal   int64  `json:"upTotal"`
	DownTotal int64  `json:"downTotal"`
	MemMB     uint64 `json:"memMB"`
	DialErr   uint64 `json:"dialErr"`
	DnsErr    uint64 `json:"dnsErr"`
}

// classifyMihomoLogLine 判断一行 mihomo 日志是不是「拨号失败」，以及失败原因是不是 DNS。
//
// 形状来自 tunnel/tunnel.go：`[TCP] dial <proxy> <src> --> <dst> error: <err>`。
// DNS 失败不会单独打一条日志，而是包在拨号错误里（`lookup foo.com: no such host`），
// 所以只能从 error 文本里识别。
func classifyMihomoLogLine(line string) (isDial, isDNS bool) {
	idx := strings.Index(line, "] dial ")
	if idx < 0 {
		return false, false
	}
	errIdx := strings.Index(line, " error: ")
	if errIdx < idx {
		return false, false
	}
	msg := strings.ToLower(line[errIdx+len(" error: "):])
	if strings.Contains(msg, "lookup ") || strings.Contains(msg, "no such host") || strings.Contains(msg, "server misbehaving") {
		return true, true
	}
	return true, false
}

// buildMihomoDigest 把一次快照转成窗口记录（纯函数，便于单测）。
//
// 累计流量给绝对值（跨窗口可相减），新连接数按 Start 落在窗口内算。
func buildMihomoDigest(snap *statistic.Snapshot, window time.Duration, dialErr, dnsErr uint64, now time.Time) MihomoDigest {
	d := MihomoDigest{WindowMs: window.Milliseconds(), DialErr: dialErr, DnsErr: dnsErr}
	if snap == nil {
		return d
	}
	d.Conns = len(snap.Connections)
	d.UpTotal = snap.UploadTotal
	d.DownTotal = snap.DownloadTotal
	d.MemMB = snap.Memory / (1024 * 1024)
	start := now.Add(-window)
	for _, c := range snap.Connections {
		if c != nil && !c.Start.Before(start) {
			d.NewConns++
		}
	}
	return d
}

// d5Record 是写进 zt-diag 的 D5 记录（信封 + 窗口平铺）。
type d5Record struct {
	T      string `json:"t"`
	Reason string `json:"reason"`
	D      int    `json:"d"`
	MihomoDigest
}

// JSON 组装一行 D5 记录。
func (d MihomoDigest) JSON(now time.Time, reason string) ([]byte, error) {
	return json.Marshal(d5Record{
		T:            now.UTC().Format("2006-01-02T15:04:05.000") + "Z",
		Reason:       reason,
		D:            5,
		MihomoDigest: d,
	})
}
