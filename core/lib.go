//go:build cgo

package main

/*
#include <stdlib.h>
*/
import "C"

import (
	"context"
	"core/platform"
	t "core/tun"
	"core/zerotier"
	"encoding/json"
	"errors"
	"fmt"
	"github.com/metacubex/mihomo/component/dialer"
	"github.com/metacubex/mihomo/component/process"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/dns"
	"github.com/metacubex/mihomo/log"
	"golang.org/x/sync/semaphore"
	"net"
	"strings"
	"sync"
	"sync/atomic"
	"syscall"
	"unsafe"
)

func init() {
	// ZeroTier 日志分两路，不再进 mihomo 通道（2026-11-27）：
	// ① 始终写 <home>/logs/zt-events.log（4 MiB 滚动，见 zerotier/eventlog.go）；
	// ② 以独立的 ztLog 事件推给 UI 的 ZeroTier 页签。
	//
	// 为什么不再走 mihomo 日志通道：那条通道受「日志捕获记录」开关（handleStartLog/
	// handleStopLog）与 mihomo 日志等级双重过滤，而且 logCh 是无缓冲通道 —— 没人订阅时
	// 写入会阻塞。分开以后 ZT 事件不受这两个开关影响，缓冲也不会被业务连接日志挤掉。
	zerotier.Logger = func(level, format string, args ...any) {
		msg := fmt.Sprintf(format, args...)
		// 新格式优先：ZT 事件（含 [ZT-SOCKET] bind）进 zt-events 流。
		// 管线未打开（VPN 未运行的早期行）才退回旧文件 —— 这是旧文件的最后
		// 一个生产入口，迁移完成后它只会在「VPN 未启动」时被写入。
		tag := "ZT"
		if level == "warn" {
			tag = "ZT-WARN"
		}
		if !zerotier.EmitEvent(tag, "%s", msg) {
			zerotier.ZtEventRecord(level, msg)
		}
		logLevel := log.INFO
		if level == "warn" {
			logLevel = log.WARNING
		}
		sendMessage(Message{
			Type: ZtLogMessage,
			Data: log.Event{LogLevel: logLevel, Payload: msg},
		})
	}
}

var eventListener unsafe.Pointer

type TunHandler struct {
	// session 是这一代 TUN 的 listener + 数据面（flowRouter / pump）。
	// 旧实现只存 *sing_tun.Listener：拆 VPN 时没人能叫停 flowRouter（#113）。
	session  *t.Session
	callback unsafe.Pointer

	limit *semaphore.Weighted
}

// protect 由调用方注入：生产路径传 protectCurrent（按当前代解析），测试/其它
// 路径可以传自己的实现；引擎持有的是这个函数，不会再绑死在某一代 handler 上。
func (th *TunHandler) start(fd int, stack, address, dns string, protect func(int) bool) {
	runLock.Lock()
	defer runLock.Unlock()
	_ = th.limit.Acquire(context.TODO(), 4)
	defer th.limit.Release(4)
	th.initHook()
	sess := t.Start(fd, stack, address, dns, protect)
	if sess != nil {
		log.Infoln("TUN address: %v", sess.Address())
		th.session = sess
		return
	}
	th.clear()
}

// protectFd 是 VpnService.protect 的原始桥接（无 listener 前置检查），
// 供 ZeroTier 物理 UDP socket 使用：ZT socket 在 t.Start 内部创建，早于
// sing_tun.Listener 就绪，handleProtect 的 th.session == nil 检查会跳过它。
// 返回 false = protect 失败（socket 仍会被自己的 TUN 捕获）。ZeroTier
// engine 对 false 是 fail closed；mihomo 的 handleProtect 继续保持忽略。
func (th *TunHandler) protectFd(fd int) bool {
	if th.callback == nil {
		return false
	}
	return protect(th.callback, fd)
}

func (th *TunHandler) close() {
	_ = th.limit.Acquire(context.TODO(), 4)
	defer th.limit.Release(4)
	th.clear()
}

func (th *TunHandler) clear() {
	th.removeHook()
	hadSession := th.session != nil
	if th.session != nil {
		// 同步停 listener + 数据面：关 sing_tun listener 不会叫停 flowRouter
		// （AF_UNIX DGRAM 关对端不唤醒 Read，实测），必须走 Session.Close（#113）。
		_ = th.session.Close()
	}
	if th.callback != nil {
		releaseObject(th.callback)
	}
	th.callback = nil
	th.session = nil
	zerotier.Infof("[TUN] handler cleared hadSession=%v", hadSession)
}

func (th *TunHandler) handleProtect(fd int) {
	_ = th.limit.Acquire(context.Background(), 1)
	defer th.limit.Release(1)

	if th.session == nil {
		return
	}

	_ = protect(th.callback, fd)
}

func (th *TunHandler) handleResolveProcess(source, target net.Addr) string {
	_ = th.limit.Acquire(context.Background(), 1)
	defer th.limit.Release(1)

	if th.session == nil {
		return ""
	}
	var protocol int
	uid := -1
	switch source.Network() {
	case "udp", "udp4", "udp6":
		protocol = syscall.IPPROTO_UDP
	case "tcp", "tcp4", "tcp6":
		protocol = syscall.IPPROTO_TCP
	}
	if version < 29 {
		uid = platform.QuerySocketUidFromProcFs(source, target)
	}
	return resolveProcess(th.callback, protocol, source.String(), target.String(), uid)
}

func (th *TunHandler) initHook() {
	dialer.DefaultSocketHook = func(network, address string, conn syscall.RawConn) error {
		if platform.ShouldBlockConnection() {
			return errBlocked
		}
		return conn.Control(func(fd uintptr) {
			if h := currentTunHandler(); h != nil {
				h.handleProtect(int(fd))
			}
		})
	}
	process.DefaultPackageNameResolver = func(metadata *constant.Metadata) (string, error) {
		src, dst := metadata.RawSrcAddr, metadata.RawDstAddr
		if src == nil || dst == nil {
			return "", process.ErrInvalidNetwork
		}
		if h := currentTunHandler(); h != nil {
			return h.handleResolveProcess(src, dst), nil
		}
		return "", nil
	}
}

func (th *TunHandler) removeHook() {
	dialer.DefaultSocketHook = nil
	process.DefaultPackageNameResolver = nil
}

var (
	tunLock    sync.Mutex
	errBlocked = errors.New("blocked")
	// tunHandler 每次 TUN 启动都会换成新实例。ZeroTier 引擎可能比 TUN 活得久
	// （watchdog 的节点重启跑在引擎里），如果它保存的是某一代 handler 的方法值，
	// TUN 换代后就会读到已释放的 callback → protect=false → 引擎启动被判失败。
	// 2026-12-03 真机：protect(fd=145) failed: socket would loop back into our
	// own TUN，正是「关 VPN → 立刻重开」时撞上的。所以对外只暴露一个按当前
	// handler 动态解析的 protect，用原子指针保证换代时不撕裂。
	tunHandlerPtr atomic.Pointer[TunHandler]
)

func currentTunHandler() *TunHandler { return tunHandlerPtr.Load() }

// protectCurrent 是给 ZeroTier 引擎/flow router 用的 protect 入口：
// 每次调用都解析**当前**这一代 TUN handler，而不是启动那一刻的那一代。
func protectCurrent(fd int) bool {
	h := currentTunHandler()
	if h == nil {
		return false
	}
	return h.protectFd(fd)
}

func handleStopTun() {
	tunLock.Lock()
	defer tunLock.Unlock()
	stopTunLocked()
}

// stopTunLocked 关掉当前 TUN 会话（listener + 数据面 + ZT engine）并清空槽位。
// 调用方必须持有 tunLock。同步等待数据面停稳：返回后旧 flowRouter 已不再消费
// eng.Frames()、旧 engine 已停（#113）。槽位在 close 之后才清空，让停的过程中
// protectCurrent 仍能解析到这一代 callback。
func stopTunLocked() {
	if h := currentTunHandler(); h != nil {
		h.close()
		tunHandlerPtr.Store(nil)
	}
}

func handleStartTun(callback unsafe.Pointer, fd int, stack, address, dns string) {
	tunLock.Lock()
	defer tunLock.Unlock()
	// stop + create 必须在同一个临界区：旧实现先 handleStopTun()（自己拿放一次
	// tunLock）再拿锁新建，两次交错的 establishment 会各自看到同一个旧 handler，
	// 后一次 Store 把前一次的 handler 覆盖掉且从不 close 它 —— 那个 handler 的
	// flowRouter 就永远活着（#113）。
	stopTunLocked()
	if fd == 0 {
		return
	}
	h := &TunHandler{
		callback: callback,
		limit:    semaphore.NewWeighted(4),
	}
	tunHandlerPtr.Store(h)
	h.start(fd, stack, address, dns, protectCurrent)
}

func handleUpdateDns(value string) {
	go func() {
		log.Infoln("[DNS] updateDns %s", value)
		dns.UpdateSystemDNS(strings.Split(value, ","))
		dns.FlushCacheWithDefaultResolver()
	}()
}

func (response MethodResponse) send() {
	data, err := response.JSON()
	if err != nil {
		return
	}
	invokeResult(response.callback, string(data))
	releaseObject(response.callback)
}

func handlePlatformMethodCall(call *MethodCall, response MethodResponse) bool {
	switch call.Method {
	case updateDnsMethod:
		value := ""
		if !decodeMethodArguments(call, response, &value) {
			return true
		}
		handleUpdateDns(value)
		response.success(true)
		return true
	}
	return false
}

//export invokeMethod
func invokeMethod(callback unsafe.Pointer, paramsChar *C.char) {
	params := takeCString(paramsChar)
	call := &MethodCall{}
	err := json.Unmarshal([]byte(params), call)
	if err != nil {
		response := MethodResponse{callback: callback}
		response.failure("invalid_method_call", err.Error(), nil)
		return
	}
	response := MethodResponse{
		ID:       call.ID,
		callback: callback,
	}
	go handleMethodCall(call, response)
}

//export startTUN
func startTUN(callback unsafe.Pointer, fd C.int, stackChar, addressChar, dnsChar *C.char) bool {
	handleStartTun(callback, int(fd), takeCString(stackChar), takeCString(addressChar), takeCString(dnsChar))
	if !isRunning {
		handleStartListener()
	} else {
		handleResetConnections()
	}
	return true
}

//export quickSetup
func quickSetup(callback unsafe.Pointer, initParamsChar *C.char, setupParamsChar *C.char) {
	go func() {
		defer releaseObject(callback)
		initParamsString := takeCString(initParamsChar)
		setupParamsString := takeCString(setupParamsChar)
		initParams := InitParams{}
		if err := json.Unmarshal([]byte(initParamsString), &initParams); err != nil || !handleInitClash(&initParams) {
			invokeResult(callback, "init failed")
			return
		}
		isRunning = true
		setupParams := defaultSetupParams()
		if err := UnmarshalJson([]byte(setupParamsString), setupParams); err != nil {
			invokeResult(callback, err.Error())
			return
		}
		message := handleSetupConfig(setupParams)
		invokeResult(callback, message)
	}()
}

//export setEventListener
func setEventListener(listener unsafe.Pointer) {
	if eventListener != nil || listener == nil {
		releaseObject(eventListener)
	}
	eventListener = listener
}

//export getTotalTraffic
func getTotalTraffic(onlyStatisticsProxy bool) *C.char {
	return C.CString(marshalResult(handleGetTotalTraffic(onlyStatisticsProxy)))
}

//export getTraffic
func getTraffic(onlyStatisticsProxy bool) *C.char {
	return C.CString(marshalResult(handleGetTraffic(onlyStatisticsProxy)))
}

func marshalResult(value any) string {
	data, err := json.Marshal(value)
	if err != nil {
		logError("Result marshal error: %v", err)
		return ""
	}
	return string(data)
}

func sendMessageBatch(messages []Message) {
	if eventListener == nil {
		return
	}
	arguments, err := json.Marshal(messages)
	if err != nil {
		logError("Message batch marshal error: %v", err)
		return
	}
	call := MethodCall{
		Method:    messageMethod,
		Arguments: arguments,
	}
	data, err := json.Marshal(call)
	if err != nil {
		logError("MethodCall marshal error: method=%s err=%v", call.Method, err)
		return
	}
	invokeResult(eventListener, string(data))
}

//export stopTun
func stopTun() {
	handleStopTun()
	if isRunning {
		handleStopListener()
	}
}

//export suspend
func suspend(suspended bool) {
	handleSuspend(suspended)
}

//export forceGC
func forceGC() {
	handleForceGC()
}

//export updateDns
func updateDns(s *C.char) {
	handleUpdateDns(takeCString(s))
}
