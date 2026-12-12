//go:build cgo

package zerotier

// 日志管线的接线层（2026-12-09）。
//
// 职责边界（用户定）：**只记录已经发生的事实，不参与 ZT 的任何决策**。
//   - sendto 返回处：C 侧把「实际返回值 + errno + 目的端点」写进一个有界环，
//     写端只做原子自增 + 定长拷贝（不加锁、不分配、不调用 Go）；Go 侧 200 ms
//     轮询取走，喂给 incident 状态机。**数据面不经过 Go**。
//   - rebind / node restart：在 RebuildSocket / RestartNode 两个唯一边界上记
//     「谁触发、旧/新代次、成功还是失败」，不推导「远端收到了」或「已经恢复」。
//   - watchdog：只有实际执行了动作（reason 以 watchdog: 开头）才通知状态机；
//     仅检查、仅告警不记。
//
// 失败一律不影响网络：管线建不起来就保持 nil，所有调用点都 nil-safe。

/*
#include <stdint.h>
#include "wrapper.h"
*/
import "C"

import (
	"encoding/binary"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"sync/atomic"
	"time"
	"unsafe"

	"core/logarchive"
	"core/logpipe"
)

const (
	// detailPerPoll 是 detail 档每轮（200 ms）最多落的逐条失败行数。
	// 8/轮 ≈ 40 条/s 上限：足够解释“为什么失败”，不会把容量吃掉。
	detailPerPoll = 8

	ztLogPollInterval = 200 * time.Millisecond
	ztLogCloseTimeout = 5 * time.Second
	cSendErrSlots     = int(C.FLCLASHTIER_ZT_SENDERR_SLOTS)
)

var (
	ztLogMu   sync.Mutex
	ztLogPipe *logpipe.Pipeline
	ztLogStop chan struct{}
	ztLogRuns atomic.Uint32
)

// sendErrFact 是一条 sendto 失败事实（从 C 环里取出来之后的形式）。
type sendErrFact struct {
	Seq    uint64
	FD     int32
	Errno  int32
	Family uint8
	Port   uint16
	Addr   string
}

// sendErrSource 可注入，单测不需要真 C 环。
type sendErrSource interface {
	Drain(last *uint64, out []sendErrFact, missed *uint64) int
}

type cgoSendErrs struct{}

func (cgoSendErrs) Drain(last *uint64, out []sendErrFact, missed *uint64) int {
	var buf [cSendErrSlots]C.flclashtier_zt_senderr
	var m C.uint64_t
	n := int(C.flclashtier_zt_senderr_drain(
		(*C.uint64_t)(unsafe.Pointer(last)), &buf[0], C.int(len(buf)), &m))
	if missed != nil {
		*missed += uint64(m)
	}
	if n > len(out) {
		n = len(out)
	}
	for i := 0; i < n; i++ {
		b := buf[i]
		f := sendErrFact{
			Seq:    uint64(b.seq),
			FD:     int32(b.fd),
			Errno:  int32(b.err),
			Family: uint8(b.family),
			Port:   uint16(b.port),
		}
		switch f.Family {
		case 4:
			ip := make(net.IP, 4)
			for k := 0; k < 4; k++ {
				ip[k] = byte(b.addr[k])
			}
			f.Addr = ip.String()
		case 6:
			ip := make(net.IP, 16)
			for k := 0; k < 16; k++ {
				ip[k] = byte(b.addr[k])
			}
			f.Addr = ip.String()
		}
		out[i] = f
	}
	return n
}

// ---- 生命周期 ----

// ztLogOpen 在 start() 里调用；**幂等**：node restart 会再次走到 start()，
// 但那不是新的 VPN 运行实例（runId 不变、文件不重建）。
func ztLogOpen() {
	ztLogMu.Lock()
	if ztLogPipe != nil {
		ztLogMu.Unlock()
		return
	}
	ztLogMu.Unlock()

	home := ztLogHome()
	if home == "" {
		return // 拿不到目录就不开管线：不能因为日志把网络弄挂
	}
	p, err := logpipe.New(logpipe.Config{
		Layout: logarchive.Layout{
			LiveDir:    filepath.Join(home, "logs", "live"),
			ArchiveDir: filepath.Join(home, "logs", "archive"),
			// 日界用设备本地时区：Dart 启动时把偏移推下来（setLogTimezone）。
			// 行首时间始终是 UTC；这里只影响分卷命名与日包日切。
			Location: logLocation(),
			// 容量预算与日归档同源（设置页写入）。
			MaxBytes: LogBudget(),
		},
		RunID:        uint16(ztLogRuns.Add(1) & 0xffff),
		BootID:       bootIDShort(),
		Verbosity:    LogVerbosity(),
		Gens:         currentGens,
		CloseTimeout: ztLogCloseTimeout,
	})
	if err != nil {
		return
	}

	stop := make(chan struct{})
	ztLogMu.Lock()
	ztLogPipe, ztLogStop = p, stop
	ztLogMu.Unlock()

	p.Critical(logpipe.Events, "ZT", "run start run=%d verbosity=%s format=2 tz=%s", uint64(ztLogRuns.Load()), p.Stats().Verbosity, tzLabel())
	go ztLogLoop(p, stop)
}

func ztLogClose(reason string) {
	ztLogMu.Lock()
	p, stop := ztLogPipe, ztLogStop
	ztLogPipe, ztLogStop = nil, nil
	ztLogMu.Unlock()
	if p == nil {
		return
	}
	if stop != nil {
		close(stop)
	}
	_ = p.Close(reason)
}

// ztTZOffsetMin 是设备时区偏移（分钟，东八区=480）；0 = 未设置（按 UTC）。
var ztTZOffsetMin atomic.Int32

// SetLogTimezone 由 Dart 在启动时调用，把设备时区偏移固定到本次 run。
// 只影响分卷/日包的「日」边界，不影响行首时间（始终 UTC）。
func SetLogTimezone(offsetMin int) {
	if offsetMin < -14*60 || offsetMin > 14*60 {
		return
	}
	ztTZOffsetMin.Store(int32(offsetMin))
}

func logLocation() *time.Location {
	off := ztTZOffsetMin.Load()
	if off == 0 {
		return time.UTC
	}
	return time.FixedZone("local", int(off)*60)
}

// tzLabel 把日界时区写成 `UTC` / `+08:00`。
//
// 必须写实际值：文件名里的“日/半卷”是**创建时的本地墙钟**，研究侧要能用
// 启动行自解释“这份日志是按哪个时区切的”（2026-12-12 审计 P2-2：这里曾硬编码 tz=UTC）。
func tzLabel() string {
	loc := logLocation()
	if loc == time.UTC {
		return "UTC"
	}
	_, off := time.Now().In(loc).Zone()
	sign := "+"
	if off < 0 {
		sign = "-"
		off = -off
	}
	return fmt.Sprintf("%s%02d:%02d", sign, off/3600, (off%3600)/60)
}

func currentPipe() *logpipe.Pipeline {
	ztLogMu.Lock()
	defer ztLogMu.Unlock()
	return ztLogPipe
}

// EmitDatapath 把数据面采样行写进 zt-datapath 流。
//
// 唯一生产者是 flowRouter 的 1 秒 ticker（不在数据面收发路径上），
// 管线未打开时返回 false，调用方照旧写旧滚动文件 —— 不阻塞、不报错。
//
// 行的格式由管线统一补：`<UTC ts> [ZT] <msg> | w=… r=… s=…`。调用方传的
// msg 不带 "[ZT] " 前缀（前缀由管线加），这样旧导出里 `[ZT] datapath`
// 的匹配规则（research_pack.py 的 _TS_DP 等）继续成立。
func EmitDatapath(msg string) bool {
	p := currentPipe()
	if p == nil {
		return false
	}
	return p.Event(logpipe.Datapath, "ZT", "%s", msg)
}

// AppDiagStream 暴露 app-diag 流名给适配器（避免在 appdiag.go 里再引一次 logpipe）。
func AppDiagStream() logpipe.Stream { return logpipe.AppDiag }

// EmitEvent 把一条事件写进 zt-events 流（供仍在旧路径上的调用点迁移过来）。
// 管线未打开时返回 false，调用方自行决定是否保留旧路径。
func EmitEvent(tag, format string, args ...any) bool {
	p := currentPipe()
	if p == nil {
		return false
	}
	return p.Event(logpipe.Events, tag, format, args...)
}

// EmitDiag 把一条诊断快照写进 zt-diag 流。
//
// 正文是完整 JSON（管线给 diag/app-diag 的单行预算是 4 KB，不会被 240 B 截断）。
// 行首时间与 [ZT-DIAG] 标签由管线补；解析侧从第一个 '{' 起读即可，不需要
// 关心前缀。
func EmitDiag(jsonLine []byte) bool {
	p := currentPipe()
	if p == nil {
		return false
	}
	return p.Event(logpipe.Diag, "ZT-DIAG", "%s", string(jsonLine))
}

// ---- 轮询：事实 → 状态机 ----

type logPoller struct {
	pipe        *logpipe.Pipeline
	src         sendErrSource
	counters    func() (sendOK, framesRx uint64)
	last        uint64
	missed      uint64
	missedSeen  uint64
	missedForD1 uint64
	facts       []sendErrFact
	agg         SendFailAgg // D1：窗口聚合（1 s 一行，没失败不写）
	lastOK      uint64
	lastFrames  uint64
	initialized bool

	// detail 档的逐条计数（每轮重置）：只给“为什么失败”，不给“失败多少”。
	detailEmitted int
	detailOmitted int
}

func (lp *logPoller) step() {
	n := lp.src.Drain(&lp.last, lp.facts, &lp.missed)
	for i := 0; i < n; i++ {
		f := lp.facts[i]
		lp.pipe.ObserveSendFailure(int(f.Errno))
		lp.agg.Add(f)
		lp.pipe.Deep("SENDERR", "seq=%d fd=%d errno=%d dst=%s:%d fam=%d",
			f.Seq, f.FD, f.Errno, f.Addr, f.Port, f.Family)
		// detail 档：逐条失败事实落 zt-diag（端点 + errno + 序号）。
		// 每轮上限 detailPerPoll 条，超出计 omitted —— 有界、不静默。
		if LogDetailEnabled() {
			if lp.detailEmitted < detailPerPoll {
				lp.pipe.Event(logpipe.Diag, "ZT-SENDER",
					"seq=%d fd=%d errno=%d dst=%s:%d fam=%d",
					f.Seq, f.FD, f.Errno, f.Addr, f.Port, f.Family)
				lp.detailEmitted++
			} else {
				lp.detailOmitted++
			}
		}
	}
	// D1：环里被覆盖丢掉的条数也要进窗口（不能静默）。
	if lp.missed > lp.missedForD1 {
		lp.agg.AddMissed(lp.missed - lp.missedForD1)
		lp.missedForD1 = lp.missed
	}
	// D1：1 s 一行窗口摘要；没失败就不落盘。
	if s, ok := lp.agg.Flush(time.Now()); ok {
		if b, err := s.JSON(time.Now(), "sendto-fail"); err == nil {
			lp.pipe.Event(logpipe.Diag, "ZT-DIAG", "%s", string(b))
		}
	}
	if lp.missed > lp.missedSeen {
		lp.pipe.Critical(logpipe.Events, "ZT-LOG", "senderr ring overflow dropped=%d", lp.missed-lp.missedSeen)
		lp.missedSeen = lp.missed
	}
	if LogDetailEnabled() && lp.detailOmitted > 0 {
		lp.pipe.Event(logpipe.Diag, "ZT-SENDER",
			"detail-omitted count=%d cap=%d/poll", lp.detailOmitted, detailPerPoll)
	}
	lp.detailEmitted, lp.detailOmitted = 0, 0

	ok, frames := lp.counters()
	if !lp.initialized {
		lp.lastOK, lp.lastFrames, lp.initialized = ok, frames, true
		return
	}
	if ok != lp.lastOK {
		// sendto 成功只证明本地调用成功；只有业务帧同时前进才算恢复。
		lp.pipe.ObserveSendSuccess(frames > lp.lastFrames)
		lp.lastOK, lp.lastFrames = ok, frames
	}
}

func ztLogLoop(p *logpipe.Pipeline, stop <-chan struct{}) {
	t := time.NewTicker(ztLogPollInterval)
	defer t.Stop()
	lp := &logPoller{
		pipe:     p,
		src:      cgoSendErrs{},
		counters: wireProgress,
		facts:    make([]sendErrFact, cSendErrSlots),
	}
	for {
		select {
		case <-stop:
			return
		case <-t.C:
			lp.step()
		}
	}
}

// ---- 事实入口（engine 调用）----

// ztLogRebind 在 RebuildSocket 返回后调用：只记「谁触发、旧/新代次、成败」。
func ztLogRebind(reason string, prevGen, newGen uint64, err error) {
	p := currentPipe()
	if p == nil {
		return
	}
	if strings.HasPrefix(reason, "watchdog:") {
		p.ObserveWatchdogAction("socket-rebuild")
	}
	if err != nil {
		p.Critical(logpipe.Events, "ZT-SOCKET", "rebind-failed reason=%q prevGen=%d err=%q",
			reason, prevGen, err.Error())
		return
	}
	p.Critical(logpipe.Events, "ZT-SOCKET", "rebind-ok reason=%q prevGen=%d newGen=%d",
		reason, prevGen, newGen)
}

// ztLogNodeRestart 在 RestartNode 返回后调用。
func ztLogNodeRestart(reason string, prevGen, newGen uint64, err error) {
	p := currentPipe()
	if p == nil {
		return
	}
	if strings.HasPrefix(reason, "watchdog:") {
		p.ObserveWatchdogAction("node-restart")
	}
	if err != nil {
		p.Critical(logpipe.Events, "ZT-NODE", "restart-failed reason=%q prevGen=%d err=%q",
			reason, prevGen, err.Error())
		return
	}
	p.Critical(logpipe.Events, "ZT-NODE", "restart-ok reason=%q prevGen=%d newGen=%d",
		reason, prevGen, newGen)
}

// ---- 小工具 ----

// ztLogNoteSendErr4 往 C 环里记一条 sendto 硬失败事实。
// 生产路径由 wrapper.cpp 直接调用；这里是 Go 侧入口（包内测试也走它 ——
// Go 不允许在 _test.go 里 import "C"）。
func ztLogNoteSendErr4(fd, errno int, ip string, port int) bool {
	ip4 := net.ParseIP(ip).To4()
	if ip4 == nil {
		return false
	}
	C.flclashtier_zt_senderr_note4(C.int(fd), C.int(errno),
		C.uint32_t(binary.BigEndian.Uint32(ip4)), C.uint16_t(port))
	return true
}

// ztLogDrainSendErrs 取走 seq > *last 的事实；返回条目与被覆盖丢弃数。
func ztLogDrainSendErrs(last *uint64) ([]sendErrFact, uint64) {
	out := make([]sendErrFact, cSendErrSlots)
	var missed uint64
	n := cgoSendErrs{}.Drain(last, out, &missed)
	return out[:n], missed
}

func ztLogHome() string {
	ztEventMu.Lock()
	defer ztEventMu.Unlock()
	return ztEventHome
}

func currentGens() (uint64, uint64) {
	e := currentEngine()
	if e == nil {
		return 0, 0
	}
	return e.socketGen.Load(), e.nodeGen.Load()
}

// wireProgress 返回 (sendto 成功累计, 业务帧接收累计)。read-only。
func wireProgress() (uint64, uint64) {
	var ok, eagain, enobufs, other C.uint64_t
	C.flclashtier_zt_wire_send_stats(&ok, &eagain, &enobufs, &other)
	var frames uint64
	if e := currentEngine(); e != nil {
		frames = e.ztFramesRx.Load()
	}
	return uint64(ok), frames
}

// bootIDShort 读启动标识前 8 个字符；读不到就留空（header 会 omit）。
func bootIDShort() string {
	b, err := os.ReadFile("/proc/sys/kernel/random/boot_id")
	if err != nil {
		return ""
	}
	s := strings.ReplaceAll(strings.TrimSpace(string(b)), "-", "")
	if len(s) > 8 {
		s = s[:8]
	}
	return s
}
