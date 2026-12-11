//go:build cgo

package zerotier

/*
#include "wrapper.h"
*/
import "C"

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"time"
)

// 诊断快照（2026-11-24 用户要求）。
//
// 为什么需要：App 日志缓冲只有 500 条，导出时往往只剩最后几分钟，而数据面
// 故障常常发生在几十分钟～几小时之前。诊断快照不依赖日志等级、不怕日志被
// 清空、按固定周期落盘，导出时随日志一起带上，事后能完整复原时间线。
//
// 每行一个 JSON：
//
//	{"t":"2026-11-24T21:19:23.123","reason":"engine-start",
//	 "status":{ ... RuntimeStatus ... },
//	 "sendErrno":"last=ENETUNREACH(101) ENETUNREACH(101)=42",
//	 "goroutines":37,"restarting":false,"framesTx":12,"framesRx":0}
//
// 读法：status 里已经带了引擎状态 / nodeGen / socketGen / 对端表 / 健康判据 /
// 自愈计数 / 收发与错误分类，外加 sendErrno 的 errno 直方图——「wire tx err」
// 在 datapath 摘要里只是合计值，看不出是本地 buffer 满（EAGAIN/ENOBUFS）还是
// 网络没了（ENETUNREACH/EHOSTUNREACH），而换网排障恰恰靠这个区分。
const (
	diagFileName = "zt-diag.log"
	diagMaxBytes = 2 << 20          // 2 MiB 滚动
	diagFastGap  = 15 * time.Second // 异常/故障期间
	diagSlowGap  = 60 * time.Second // 平时
)

var (
	diagMu     sync.Mutex
	diagFile   *os.File
	diagSize   int64
	diagPath   string
	diagHome   string
	diagLastAt time.Time
	diagLastHl string
)

// diagSetHome 由 start() 调用：诊断文件放在 App 私有目录的 logs/ 下。
func diagSetHome(home string) {
	diagMu.Lock()
	diagHome = home
	diagMu.Unlock()
}

// DiagLogPath 返回诊断快照文件路径（未初始化时为空）。
func DiagLogPath() string {
	diagMu.Lock()
	defer diagMu.Unlock()
	return diagPath
}

// ResetDiagLog 清空诊断快照（当前文件 + .1 归档），由「导出成功后清空」调用（#82）。
//
// 为什么必须一起清：zt-diag 每 15–60 s 一行、每行约 2 KB，8 小时就有 1+ MB，
// 加上 .1 归档可到 3 MB——它不在 datapath/events 的清空范围里，于是每次
// 「增量导出」都把它整份重新打包一遍（2026-12-03 实测占一次导出解压体积的 99.5%）。
// 内容已经在导出包（以及 logs/export/ 的最近 10 份）里，清空后只写新增。
func ResetDiagLog() bool {
	diagMu.Lock()
	defer diagMu.Unlock()
	if diagHome == "" {
		return false
	}
	path := filepath.Join(diagHome, "logs", diagFileName)
	if diagFile != nil {
		_ = diagFile.Close()
		diagFile = nil
	}
	_ = os.Remove(path + ".1")
	if err := os.Truncate(path, 0); err != nil && !os.IsNotExist(err) {
		return false
	}
	diagSize = 0
	diagPath = path
	// 让清空后的第一拍立刻写一行基线，而不是等满 60 s。
	diagLastAt = time.Time{}
	return true
}

func diagAppend(line []byte) {
	diagMu.Lock()
	defer diagMu.Unlock()
	if diagHome == "" {
		return
	}
	path := filepath.Join(diagHome, "logs", diagFileName)
	if diagFile == nil || diagPath != path {
		if diagFile != nil {
			_ = diagFile.Close()
			diagFile = nil
		}
		if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
			return
		}
		f, err := os.OpenFile(path, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0o644)
		if err != nil {
			return
		}
		if st, err := f.Stat(); err == nil {
			diagSize = st.Size()
		}
		diagFile, diagPath = f, path
	}
	if diagSize+int64(len(line)) > diagMaxBytes {
		_ = diagFile.Close()
		diagFile = nil
		_ = os.Rename(path, path+".1")
		f, err := os.OpenFile(path, os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0o644)
		if err != nil {
			return
		}
		diagFile, diagSize = f, 0
	}
	if n, err := diagFile.Write(line); err == nil {
		diagSize += int64(n)
	}
}

// DiagSnapshot 写一行诊断快照。reason 说明为什么写这一次
// （engine-start / socket-bind / socket-rebind / node-restart-* / health:* /
// teardown-* / periodic …），事后可以按原因过滤。
func (e *Engine) DiagSnapshot(reason string) {
	rec := map[string]any{
		"t":          time.Now().Format("2006-01-02T15:04:05.000"),
		"reason":     reason,
		"status":     GetRuntimeStatus(),
		"sendErrno":  wireSendErrnoSummary(),
		"goroutines": runtime.NumGoroutine(),
		"sock":       e.diagSocketInfo(),
		"metrics":    e.metricsSnapshot(),
	}
	if e != nil {
		rec["restarting"] = e.restarting.Load()
		rec["framesTx"] = e.ztFramesTx.Load()
		rec["framesRx"] = e.ztFramesRx.Load()
	}
	b, err := json.Marshal(rec)
	if err != nil {
		return
	}
	diagAppend(append(b, '\n'))
	// 同一条快照也进新管线（logs/live/zt-diag-*.log）：日包与日志库不再依赖
	// 旧滚动文件。管线未打开时这里返回 false，旧文件那条路径照旧工作。
	EmitDiag(b)
}

// coreMetricValues 读一次 core 的 verb 级累计计数（只读）。
// 返回长度就是 ABI 宽度；链路断了（核心库没重编/符号缺）时长度会是 0。
func coreMetricValues() []uint64 {
	const n = 18
	var raw [n]C.uint64_t
	got := int(C.flclashtier_zt_metrics(&raw[0], C.int(n)))
	out := make([]uint64, got)
	for i := range out {
		out[i] = uint64(raw[i])
	}
	return out
}

// metricsSnapshot 导出 core 的 verb 级累计计数（只读，不新增计数点）。
//
// 语义（详见 kb/projects/flclashtier/metrics-export-semantics.md）：
//   - 累计值覆盖整个**进程**生命周期；Engine/ZT_Node 重建不会重置它们，
//     所以计数变小只可能是进程重启（或溢出），不可能是“重建 Engine”；
//   - frame_out / ext_frame_out 在 Switch::send 里、**档位选择之前** +1，
//     表示“core 想发多少帧”，不是“发出了多少帧”；
//   - ok_in 是收到的所有 VERB_OK（含迟到的、不在期望表里的）；ok_out 是本端
//     因 HELLO/WHOIS/ECHO/EXT_FRAME(ACK 请求)/CONFIG/MULTICAST 发出的 OK 合计；
//   - echo_out 在 ECHO 发包前 +1（attemptToContactAt，14 s 心跳），是尝试数。
func (e *Engine) metricsSnapshot() map[string]any {
	vals := coreMetricValues()
	names := []string{
		"frame_in", "ext_frame_in", "frame_out", "ext_frame_out",
		"ok_in", "ok_out", "echo_in", "echo_out",
		"hello_in", "hello_out", "error_in", "error_out",
		"ack_in", "ack_out", "push_direct_paths_in",
		"rendezvous_in", "whois_in", "multicast_like_in",
	}
	m := make(map[string]any, len(vals)+2)
	for i, v := range vals {
		if i < len(names) {
			m[names[i]] = v
		}
	}
	if e != nil {
		m["nodeGen"] = e.nodeGen.Load()
		m["socketGen"] = e.socketGen.Load()
	}
	return m
}

// diagSocketInfo 报告物理 socket 的地址族与收发分族计数。
// 为什么必须分族：IPv4 通、IPv6 不通（或反之）在蜂窝/VPN 场景里是常态，
// 合计计数看不出来；2026-11-24 的 EAFNOSUPPORT 就是靠 last errno 才认出来的。
func (e *Engine) diagSocketInfo() map[string]any {
	var v4ok, v4err, v6ok, v6err C.uint64_t
	C.flclashtier_zt_send_family_stats(&v4ok, &v4err, &v6ok, &v6err)
	info := map[string]any{
		"txV4Ok":   uint64(v4ok),
		"txV4Err":  uint64(v4err),
		"txV6Ok":   uint64(v6ok),
		"txV6Err":  uint64(v6err),
		"rxV6Pkts": e.wireRx6Pkts.Load(),
	}
	if c := e.udpConn.Load(); c != nil {
		info["localV4"] = c.LocalAddr().String()
	}
	if c := e.udpConn6.Load(); c != nil {
		info["localV6"] = c.LocalAddr().String()
	}
	return info
}

// diagPeriodic 由 socketWatchdog 每 5s 调一次：健康状态变化立刻补一行；
// 异常（stalled/rebuilding/unknown 或帧冻结 ≥30s）时 15s 一行，平时 60s 一行。
func (e *Engine) diagPeriodic(now time.Time) {
	link := e.linkStats(now)
	hl := link.Health
	anomaly := hl != healthOK && hl != healthIdle
	if link.FramesFrozenMs != nil && *link.FramesFrozenMs >= 30_000 {
		anomaly = true
	}
	gap := diagSlowGap
	if anomaly {
		gap = diagFastGap
	}

	diagMu.Lock()
	lastAt, lastHl := diagLastAt, diagLastHl
	diagMu.Unlock()

	if hl != lastHl {
		e.DiagSnapshot("health:" + hl)
		diagMu.Lock()
		diagLastHl, diagLastAt = hl, now
		diagMu.Unlock()
		return
	}
	if !lastAt.IsZero() && now.Sub(lastAt) < gap {
		return
	}
	diagMu.Lock()
	diagLastAt = now
	diagMu.Unlock()
	e.DiagSnapshot("periodic")
}

// diagDumpGoroutines 把全部 goroutine 栈写进诊断文件。
// teardown 等 goroutine 超时时用：卡在 C core 里和「wg 内的 goroutine 同步
// 调 RestartNode → teardown 等自己」这两种死法，只有栈分得清。
func diagDumpGoroutines(reason string) {
	buf := make([]byte, 1<<20)
	n := runtime.Stack(buf, true)
	diagAppend([]byte(fmt.Sprintf("---- GOROUTINE DUMP (%s) ----\n%s---- END DUMP ----\n", reason, buf[:n])))
}

// wireSendErrnoSummary 把 sendto() 的 errno 直方图转成可读文本。
func wireSendErrnoSummary() string {
	var hist [256]C.uint64_t
	C.flclashtier_zt_send_errno_stats(&hist[0], C.int(len(hist)))
	parts := make([]string, 0, 8)
	for i, v := range hist {
		if v == 0 {
			continue
		}
		parts = append(parts, fmt.Sprintf("%s(%d)=%d", errnoName(i), i, uint64(v)))
	}
	last := int(C.flclashtier_zt_last_send_errno())
	if len(parts) == 0 {
		return fmt.Sprintf("last=%s(%d)", errnoName(last), last)
	}
	return fmt.Sprintf("last=%s(%d) %s", errnoName(last), last, strings.Join(parts, " "))
}

func errnoName(e int) string {
	switch e {
	case 0:
		return "OK"
	case 1:
		return "EPERM"
	case 9:
		return "EBADF"
	case 11:
		return "EAGAIN"
	case 12:
		return "ENOMEM"
	case 13:
		return "EACCES"
	case 16:
		return "EBUSY"
	case 22:
		return "EINVAL"
	case 32:
		return "EPIPE"
	case 88:
		return "ENOTSOCK"
	case 89:
		return "EDESTADDRREQ"
	case 90:
		return "EMSGSIZE"
	case 91:
		return "EPROTOTYPE"
	case 92:
		return "ENOPROTOOPT"
	case 95:
		return "EOPNOTSUPP"
	case 97:
		return "EAFNOSUPPORT"
	case 98:
		return "EADDRINUSE"
	case 99:
		return "EADDRNOTAVAIL"
	case 100:
		return "ENETDOWN"
	case 101:
		return "ENETUNREACH"
	case 103:
		return "ECONNABORTED"
	case 104:
		return "ECONNRESET"
	case 105:
		return "ENOBUFS"
	case 107:
		return "ENOTCONN"
	case 110:
		return "ETIMEDOUT"
	case 111:
		return "ECONNREFUSED"
	case 113:
		return "EHOSTUNREACH"
	}
	return fmt.Sprintf("errno%d", e)
}
