package main

import (
	"encoding/json"
	"github.com/metacubex/mihomo/adapter/provider"
	P "github.com/metacubex/mihomo/component/process"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
	"net/netip"
	"time"
)

type InitParams struct {
	HomeDir string `json:"home-dir"`
	Version int    `json:"version"`
}

type SetupParams struct {
	SelectedMap map[string]string `json:"selected-map"`
	TestURL     string            `json:"test-url"`
}

type UpdateParams struct {
	Tun                *tunSchema         `json:"tun"`
	AllowLan           *bool              `json:"allow-lan"`
	MixedPort          *int               `json:"mixed-port"`
	FindProcessMode    *P.FindProcessMode `json:"find-process-mode"`
	Mode               *tunnel.TunnelMode `json:"mode"`
	LogLevel           *log.LogLevel      `json:"log-level"`
	IPv6               *bool              `json:"ipv6"`
	Sniffing           *bool              `json:"sniffing"`
	TCPConcurrent      *bool              `json:"tcp-concurrent"`
	ExternalController *string            `json:"external-controller"`
	Interface          *string            `json:"interface-name"`
	UnifiedDelay       *bool              `json:"unified-delay"`
	GeoAutoUpdate      *bool              `json:"geo-auto-update"`
	GeoUpdateInterval  *int               `json:"geo-update-interval"`
}

type tunSchema struct {
	Enable       bool               `yaml:"enable" json:"enable"`
	Device       *string            `yaml:"device" json:"device"`
	Stack        *constant.TUNStack `yaml:"stack" json:"stack"`
	DNSHijack    *[]string          `yaml:"dns-hijack" json:"dns-hijack"`
	AutoRoute    *bool              `yaml:"auto-route" json:"auto-route"`
	RouteAddress *[]netip.Prefix    `yaml:"route-address" json:"route-address,omitempty"`
}

type ChangeProxyParams struct {
	GroupName string `json:"group-name"`
	ProxyName string `json:"proxy-name"`
}

type TestDelayParams struct {
	ProxyName string `json:"proxy-name"`
	TestUrl   string `json:"test-url"`
	Timeout   int64  `json:"timeout"`
}

type Traffic struct {
	Up   int64 `json:"up"`
	Down int64 `json:"down"`
}

type ExternalProvider struct {
	Name             string                     `json:"name"`
	Type             string                     `json:"type"`
	VehicleType      string                     `json:"vehicle-type"`
	Count            int                        `json:"count"`
	Path             string                     `json:"path"`
	UpdateAt         time.Time                  `json:"update-at"`
	SubscriptionInfo *provider.SubscriptionInfo `json:"subscription-info"`
}

type ProxiesData struct {
	Proxies map[string]constant.Proxy `json:"proxies"`
	All     []string                  `json:"all"`
}

const (
	messageMethod                  CoreMethod = "message"
	initClashMethod                CoreMethod = "initClash"
	getIsInitMethod                CoreMethod = "getIsInit"
	forceGcMethod                  CoreMethod = "forceGc"
	shutdownMethod                 CoreMethod = "shutdown"
	validateConfigMethod           CoreMethod = "validateConfig"
	updateConfigMethod             CoreMethod = "updateConfig"
	getProxiesMethod               CoreMethod = "getProxies"
	changeProxyMethod              CoreMethod = "changeProxy"
	getTrafficMethod               CoreMethod = "getTraffic"
	getTotalTrafficMethod          CoreMethod = "getTotalTraffic"
	resetTrafficMethod             CoreMethod = "resetTraffic"
	asyncTestDelayMethod           CoreMethod = "asyncTestDelay"
	getConnectionsMethod           CoreMethod = "getConnections"
	closeConnectionsMethod         CoreMethod = "closeConnections"
	resetConnectionsMethod         CoreMethod = "resetConnections"
	closeConnectionMethod          CoreMethod = "closeConnection"
	getExternalProvidersMethod     CoreMethod = "getExternalProviders"
	getExternalProviderMethod      CoreMethod = "getExternalProvider"
	getCountryCodeMethod           CoreMethod = "getCountryCode"
	getMemoryMethod                CoreMethod = "getMemory"
	updateGeoDataMethod            CoreMethod = "updateGeoData"
	updateExternalProviderMethod   CoreMethod = "updateExternalProvider"
	sideLoadExternalProviderMethod CoreMethod = "sideLoadExternalProvider"
	startLogMethod                 CoreMethod = "startLog"
	stopLogMethod                  CoreMethod = "stopLog"
	startListenerMethod            CoreMethod = "startListener"
	stopListenerMethod             CoreMethod = "stopListener"
	updateDnsMethod                CoreMethod = "updateDns"
	setZtLocalAddressesMethod      CoreMethod = "setZtLocalAddresses"
	crashMethod                    CoreMethod = "crash"
	setupConfigMethod              CoreMethod = "setupConfig"
	getConfigMethod                CoreMethod = "getConfig"
	clearEffectMethod              CoreMethod = "clearEffect"
	getZeroTierStatusMethod        CoreMethod = "getZeroTierStatus"
	rebuildZeroTierSocketMethod    CoreMethod = "rebuildZeroTierSocket"
	restartZeroTierNodeMethod      CoreMethod = "restartZeroTierNode"
	// ztNetState：Kotlin（PhysicalNetworkTracker）把「选中哪张网 + 绑定结果」推给
	// Go 侧，只用于日志（T2 观测补丁，2026-11-28）。不参与任何判定。
	ztNetStateMethod CoreMethod = "ztNetState"
	// ztEvent：Kotlin 推系统状态事件（WiFi 射频开关 / 屏幕 / Doze），Go 只负责
	// 打上与 zt-events 同一时钟的时间戳并落盘（#53 观测面 A/B，2026-12-01）。
	// 语义 = “事件发生时刻”，不是“宏动作时刻”，也绝不参与任何判定。
	ztEventMethod CoreMethod = "ztEvent"
	// appDiag：Kotlin 的 DiagApp 把系统/App 快照推给 Go。与 ztEvent 分开，
	// 因为它是结构化 JSON，落 zt-diag 流（[APP] 标签），不是事件行。
	appDiagMethod CoreMethod = "appDiag"
	// setLogTimezone：Dart 启动时把设备时区偏移（分钟）推给 Go，固定本次 run 的日界。
	setLogTimezoneMethod CoreMethod = "setLogTimezone"
	// resetLogs：日志导出成功后清空本机日志文件（datapath + events），
	// 让每次导出只包含上次导出之后的新内容（#79，2026-12-03）。
	resetLogsMethod CoreMethod = "resetLogs"
	// archiveLogs：日志归档的唯一实现（组包 + gzip + PUT + 回读校验 + 成功后清零）。
	// UI 按钮与广播触发都走它，见 #95。
	archiveLogsMethod CoreMethod = "archiveLogs"
	// wipeLogs：删除全部本地日志（旧滚动文件 + logs/live + logs/archive + logs/export）。
	// 必须先关日志管线再删，否则写端会把刚删的文件重建出来。
	wipeLogsMethod CoreMethod = "wipeLogs"
	// archiveDays：自动日归档（懒补做 + 7 天保留）。幂等，Dart 定时/启动时调。
	archiveDaysMethod CoreMethod = "archiveDays"
	// 日志容量预算（设置页 9 档）与库占用快照。
	setLogBudgetMethod CoreMethod = "setLogBudget"
	logStatsMethod     CoreMethod = "logStats"
	// setLogVerbosity：采集档位（brief/detail），下次打开日志管线生效。
	setLogVerbosityMethod CoreMethod = "setLogVerbosity"

	// setZeroTierConfig 是 zerotier.json 的唯一写入点（A1/A2）：
	// 局部更新 network-id / enabled，保留另一个字段。
	setZeroTierConfigMethod CoreMethod = "setZeroTierConfig"
)

type CoreMethod string

type MessageType string

type Delay struct {
	Url   string `json:"url"`
	Name  string `json:"name"`
	Value int32  `json:"value"`
}

type Message struct {
	Type MessageType `json:"type"`
	Data interface{} `json:"data"`
}

const (
	LogMessage       MessageType = "log"
	ZtLogMessage     MessageType = "ztLog"
	DelayMessage     MessageType = "delay"
	RequestMessage   MessageType = "request"
	LoadedMessage    MessageType = "loaded"
	GeoUpdateMessage MessageType = "geoUpdate"
)

type GeoUpdateStatus struct {
	Type     string `json:"type"`
	Updating bool   `json:"updating"`
	Skipped  bool   `json:"skipped,omitempty"`
	Error    string `json:"error,omitempty"`
}

func (message *Message) Json() (string, error) {
	data, err := json.Marshal(message)
	return string(data), err
}
