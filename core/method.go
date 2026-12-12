package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"runtime"
	"unsafe"

	"core/zerotier"

	"github.com/metacubex/mihomo/constant"
)

type MethodCall struct {
	ID        string          `json:"id,omitempty"`
	Method    CoreMethod      `json:"method"`
	Arguments json.RawMessage `json:"arguments"`
}

func fmtPtrBool(v *bool) string {
	if v == nil {
		return "unchanged"
	}
	return fmt.Sprintf("%v", *v)
}

func fmtPtrString(v *string) string {
	if v == nil {
		return "unchanged"
	}
	return *v
}

func (call MethodCall) decodeArguments(target any) error {
	if len(call.Arguments) == 0 || string(call.Arguments) == "null" {
		return fmt.Errorf("missing arguments")
	}
	return json.Unmarshal(call.Arguments, target)
}

func decodeMethodArguments(call *MethodCall, response MethodResponse, target any) bool {
	if err := call.decodeArguments(target); err != nil {
		response.failure(
			"invalid_arguments",
			fmt.Sprintf("invalid arguments for %s: %v", call.Method, err),
			nil,
		)
		return false
	}
	return true
}

type MethodError struct {
	Code    string `json:"code"`
	Message string `json:"message"`
	Details any    `json:"details"`
}

type MethodResponse struct {
	ID       string       `json:"id,omitempty"`
	Result   any          `json:"result"`
	Error    *MethodError `json:"error,omitempty"`
	callback unsafe.Pointer
}

func (response MethodResponse) JSON() ([]byte, error) {
	return json.Marshal(response)
}

func (response MethodResponse) success(result any) {
	response.Result = result
	response.Error = nil
	response.send()
}

func (response MethodResponse) failure(code, message string, details any) {
	response.Result = nil
	response.Error = &MethodError{
		Code:    code,
		Message: message,
		Details: details,
	}
	response.send()
}

func (response MethodResponse) notImplemented(method CoreMethod) {
	response.failure(
		"not_implemented",
		fmt.Sprintf("unknown method: %s", method),
		nil,
	)
}

func handleMethodCall(call *MethodCall, response MethodResponse) {
	// The crash method is a developer-only fatal-path test. It must bypass the
	// recovery below so the core process terminates; on Android this also
	// terminates the in-process application.
	if call.Method == crashMethod {
		handleCrash()
		return
	}
	defer func() {
		if r := recover(); r != nil {
			buf := make([]byte, 4096)
			n := runtime.Stack(buf, false)
			logError("panic in handleMethodCall(%s): %v\n%s", call.Method, r, buf[:n])
			response.failure("internal_error", fmt.Sprintf("internal panic: %v", r), nil)
		}
	}()
	switch call.Method {
	case initClashMethod:
		params := InitParams{}
		if !decodeMethodArguments(call, response, &params) {
			return
		}
		response.success(handleInitClash(&params))
		return
	case getIsInitMethod:
		response.success(handleGetIsInit())
		return
	case forceGcMethod:
		handleForceGC()
		response.success(true)
		return
	case shutdownMethod:
		response.success(handleShutdown())
		return
	case validateConfigMethod:
		path := ""
		if !decodeMethodArguments(call, response, &path) {
			return
		}
		response.success(handleValidateConfig(path))
		return
	case updateConfigMethod:
		params := UpdateParams{}
		if !decodeMethodArguments(call, response, &params) {
			return
		}
		response.success(handleUpdateConfig(&params))
		return
	case setupConfigMethod:
		params := defaultSetupParams()
		if !decodeMethodArguments(call, response, params) {
			return
		}
		response.success(handleSetupConfig(params))
		return
	case getProxiesMethod:
		response.success(handleGetProxies())
		return
	case changeProxyMethod:
		params := ChangeProxyParams{}
		if !decodeMethodArguments(call, response, &params) {
			return
		}
		handleChangeProxy(&params, func(value string) {
			response.success(value)
		})
		return
	case getTrafficMethod:
		onlyStatisticsProxy := false
		if !decodeMethodArguments(call, response, &onlyStatisticsProxy) {
			return
		}
		response.success(handleGetTraffic(onlyStatisticsProxy))
		return
	case getTotalTrafficMethod:
		onlyStatisticsProxy := false
		if !decodeMethodArguments(call, response, &onlyStatisticsProxy) {
			return
		}
		response.success(handleGetTotalTraffic(onlyStatisticsProxy))
		return
	case resetTrafficMethod:
		handleResetTraffic()
		response.success(true)
		return
	case asyncTestDelayMethod:
		params := TestDelayParams{}
		if !decodeMethodArguments(call, response, &params) {
			return
		}
		handleAsyncTestDelay(&params, func(value *Delay) {
			response.success(value)
		})
		return
	case getConnectionsMethod:
		response.success(handleGetConnections())
		return
	case closeConnectionsMethod:
		response.success(handleCloseConnections())
		return
	case resetConnectionsMethod:
		response.success(handleResetConnections())
		return
	case getConfigMethod:
		path := ""
		if !decodeMethodArguments(call, response, &path) {
			return
		}
		config, err := handleGetConfig(path)
		if err != nil {
			response.failure("core_error", err.Error(), nil)
			return
		}
		response.success(config)
		return
	case closeConnectionMethod:
		id := ""
		if !decodeMethodArguments(call, response, &id) {
			return
		}
		response.success(handleCloseConnection(id))
		return
	case getExternalProvidersMethod:
		response.success(handleGetExternalProviders())
		return
	case getExternalProviderMethod:
		externalProviderName := ""
		if !decodeMethodArguments(call, response, &externalProviderName) {
			return
		}
		response.success(handleGetExternalProvider(externalProviderName))
		return
	case updateGeoDataMethod:
		geoType := ""
		if !decodeMethodArguments(call, response, &geoType) {
			return
		}
		handleUpdateGeoData(geoType)
		response.success("")
		return
	case updateExternalProviderMethod:
		providerName := ""
		if !decodeMethodArguments(call, response, &providerName) {
			return
		}
		handleUpdateExternalProvider(providerName, func(value string) {
			response.success(value)
		})
		return
	case sideLoadExternalProviderMethod:
		params := map[string]string{}
		if !decodeMethodArguments(call, response, &params) {
			return
		}
		providerName := params["providerName"]
		data := params["data"]
		handleSideLoadExternalProvider(providerName, []byte(data), func(value string) {
			response.success(value)
		})
		return
	case startLogMethod:
		handleStartLog()
		response.success(true)
		return
	case stopLogMethod:
		handleStopLog()
		response.success(true)
		return
	case startListenerMethod:
		response.success(handleStartListener())
		return
	case stopListenerMethod:
		response.success(handleStopListener())
		return
	case getCountryCodeMethod:
		ip := ""
		if !decodeMethodArguments(call, response, &ip) {
			return
		}
		handleGetCountryCode(ip, func(value string) {
			response.success(value)
		})
		return
	case setZtLocalAddressesMethod:
		// 当前物理网络的本地地址（CSV）。ZT core 不会自己枚举 Android 网卡，
		// 不告诉它本机 v6 地址就会一直只走 v4（蜂窝上＝CGNAT，打洞分钟级）。
		addrs := ""
		if !decodeMethodArguments(call, response, &addrs) {
			return
		}
		response.success(zerotier.SetLocalInterfaceAddresses(addrs))
		return
	case getMemoryMethod:
		handleGetMemory(func(value uint64) {
			response.success(value)
		})
		return
	case clearEffectMethod:
		var profileId int64
		if !decodeMethodArguments(call, response, &profileId) {
			return
		}
		handleClearEffect(profileId, response)
		return
	case ztNetStateMethod:
		// Kotlin 侧（PhysicalNetworkTracker）推上来的换网/绑定观测（T2 观测补丁）。
		// net=validated/losing 与 bindFailures 只有 Android 侧知道，Go 只负责存起来
		// 拼进 datapath / rebind / [ZT-SWITCH] 摘要。纯观测，不影响任何判定。
		args := struct {
			Kind         string `json:"kind"`
			Net          string `json:"net"`
			Attempt      int    `json:"attempt"`
			OK           bool   `json:"ok"`
			BindFailures int    `json:"bindFailures"`
			LastErr      string `json:"lastErr"`
		}{}
		if !decodeMethodArguments(call, response, &args) {
			return
		}
		zerotier.NoteAppNetState(args.Kind, args.Net, args.Attempt, args.OK, args.BindFailures, args.LastErr)
		response.success(true)
		return
	case ztEventMethod:
		// Kotlin 推系统状态事件（#53 观测面 A/B）。Go 侧负责时间戳与落盘，
		// 保证与 [ZT-SWITCH] / rebind 行同一个时钟、同一个文件。纯观测。
		args := struct {
			Msg string `json:"msg"`
		}{}
		if !decodeMethodArguments(call, response, &args) {
			return
		}
		zerotier.NoteAppEvent(args.Msg)
		response.success(true)
		return
	case setLogTimezoneMethod:
		args := struct {
			OffsetMin int `json:"offsetMin"`
		}{}
		if !decodeMethodArguments(call, response, &args) {
			return
		}
		zerotier.SetLogTimezone(args.OffsetMin)
		response.success(true)
		return
	case appDiagMethod:
		// Kotlin 的系统/App 快照：优先写入 zt-diag 流（统一归档），
		// 管线未开时才落备用文件，避免 App 自己维护一套分卷。
		args := struct {
			Line string `json:"line"`
		}{}
		if !decodeMethodArguments(call, response, &args) {
			return
		}
		zerotier.EmitAppDiag([]byte(args.Line))
		response.success(true)
		return
	case getZeroTierStatusMethod:
		response.success(zerotier.GetRuntimeStatus())
		return
	case restartZeroTierNodeMethod:
		// 换网后重建整个 ZT Node（清掉对端旧路径）＝ 人为制造一次冷启动。
		// 实机：冷启动 <30s 连上，而只换 socket 要等路径过期 ~4 分钟。
		if err := zerotier.RestartActiveNodeForNetworkChange("connectivity changed"); err != nil {
			if errors.Is(err, zerotier.ErrNodeRestartRateLimited) {
				zerotier.Infof("[ZT] network-change node restart skipped (rate limit)")
			} else {
				zerotier.Warnf("[ZT] network-change node restart failed: %v", err)
			}
			response.success(false)
			return
		}
		response.success(true)
		return
	case rebuildZeroTierSocketMethod:
		// 主动重建物理 UDP socket（Android 换网时由 Dart 侧调用）。
		// 没有运行中的 Engine 时是 no-op：换网时 VPN 没开不需要自愈。
		if err := zerotier.RebuildActiveSocket("connectivity changed"); err != nil {
			zerotier.Warnf("[ZT-SOCKET] manual rebuild failed: %v", err)
			response.success(false)
			return
		}
		response.success(true)
		return
	case resetLogsMethod:
		// 导出成功后清空本机日志（#79 + #82）：datapath / events / diag。
		// 只清「随导出走掉」的文件；由 Dart 侧在文件已落盘 / 上传成功后才调用。
		// diag 必须一起清：它单份可到 3 MB，不清就等于每次增量导出都重传一遍
		// （2026-12-03 实测 #82）。
		resetDataPathLog()
		zerotier.ResetEventLog()
		resetDiagLogs()
		response.success(true)
		return
	case archiveLogsMethod:
		// 日志归档：格式/上传/校验全在 core/archive，这里只负责清零（#95）。
		params := ArchiveParams{}
		if !decodeMethodArguments(call, response, &params) {
			return
		}
		response.success(archiveLogs(params))
		return
	case wipeLogsMethod:
		// 日志全量删除：关闭管线 → 清旧存储 → 删三个目录（见 zerotier.WipeLogs）。
		response.success(wipeLogs())
		return
	case archiveDaysMethod:
		// 自动日归档：懒补做 + 7 天保留。正确性全在 Go，这里只传版本信息。
		params := ArchiveDaysParams{}
		if !decodeMethodArguments(call, response, &params) {
			return
		}
		response.success(archiveDays(params))
		return
	case setLogBudgetMethod:
		// 日志容量预算（设置页 9 档）：只存值，下次构造 Layout 时生效。
		args := struct {
			Bytes int64 `json:"bytes"`
		}{}
		if !decodeMethodArguments(call, response, &args) {
			return
		}
		response.success(zerotier.SetLogBudget(args.Bytes))
		return
	case logStatsMethod:
		// 库占用快照（设置页状态行）：只读，不触发清理。
		response.success(zerotier.LogStats(constant.Path.HomeDir()))
		return
	case setLogVerbosityMethod:
		// 采集档位（设置页开关）：只存值，下次打开日志管线生效。
		args := struct {
			Level string `json:"level"`
		}{}
		if !decodeMethodArguments(call, response, &args) {
			return
		}
		response.success(zerotier.SetLogVerbosity(args.Level))
		return
	case setZeroTierConfigMethod:
		// 组网偏好的单写入点（A1/A2）：只改给出的字段，保留另一个。
		// 关掉组网不清 ID，改 ID 不改「已停用」；下次启动 VPN 生效。
		args := struct {
			NetworkID *string `json:"networkId"`
			Enabled   *bool   `json:"enabled"`
		}{}
		if !decodeMethodArguments(call, response, &args) {
			return
		}
		if err := zerotier.SetZeroTierConfig(constant.Path.HomeDir(), args.NetworkID, args.Enabled); err != nil {
			zerotier.Warnf("[ZT-CFG] set config failed: %v", err)
			response.success(false)
			return
		}
		// 留一条可核对的日志：以后「开关拨了但没生效」的争论，看这一行就知道
		// core 到底收到没有（参数为 nil 表示该字段没改）。
		zerotier.Infof("[ZT-CFG] write ok: enabled=%s networkId=%s (takes effect on next VPN start)",
			fmtPtrBool(args.Enabled), fmtPtrString(args.NetworkID))
		response.success(true)
		return
	default:
		if !handlePlatformMethodCall(call, response) {
			response.notImplemented(call.Method)
		}
	}
}
