// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a zh_CN locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'zh_CN';

  static String m0(count) => "已选 ${count} 个应用";

  static String m1(count) =>
      "白名单模式：只允许选中的应用进入 VPN；黑名单模式：选中的应用不走 VPN。该模式当前已选 ${count} 个应用，切换后按这个名单生效。";

  static String m2(length) => "崩溃日志已复制到剪贴板（${length} 字符）";

  static String m3(files) => "崩溃文件: ${files}";

  static String m4(length) => "日志长度: ${length} 字符";

  static String m5(path) => "位置: ${path}";

  static String m6(count) => "${count} 天前";

  static String m7(label) => "确定删除选中的${label}吗？";

  static String m8(label) => "确定删除当前${label}吗？";

  static String m9(label) => "${label}详情";

  static String m10(label) => "${label}不能为空";

  static String m11(count) => "${count} 个条目";

  static String m12(label) => "${label}当前已存在";

  static String m13(name) => "${name} 已是最新版本";

  static String m14(name) => "${name} 已更新";

  static String m15(name) => "正在更新 ${name}...";

  static String m16(count) => "${count} 小时前";

  static String m17(count) => "${count} 小时";

  static String m18(target) => "${target} 是一个无效的策略";

  static String m19(proxyName) => "${proxyName} 是一个无效的代理";

  static String m20(providerName) => "${providerName} 是一个无效的代理集";

  static String m21(subRule) => "${subRule} 是一个无效的SUB_RULE";

  static String m22(file, size, time) => "上次交付：${file}（${size}）· ${time}";

  static String m23(error) => "：${error}";

  static String m24(kind, time) => "上次${kind}失败（${time}）";

  static String m25(appName) =>
      "1. 打开 系统设置 > 隐私与安全性\n2. 选择 定位服务\n3. 在右侧列表中找到并勾选 ${appName}\n\n完成设置后，返回应用即可正常使用。感谢您的配合。";

  static String m26(coverage) => "覆盖 ${coverage}";

  static String m27(used, limit) => "已用 ${used} / 上限 ${limit}";

  static String m28(name, size) => "已交给系统分享：${name}（${size}）";

  static String m29(count) => "${count} 分钟前";

  static String m30(count) => "${count} 个月前";

  static String m31(a) => "${a} 秒前检测";

  static String m32(a) => "混合端口 ${a}";

  static String m33(a) => "${a} 分钟（基线已复位）";

  static String m34(a) => "${a} 条路径";

  static String m35(a) => "${a} 分钟前有收包";

  static String m36(a) => "${a} 个设备对端";

  static String m37(a, b, c) => "${a} 个设备对端 · ${b} 直连 · ${c} 中继";

  static String m38(a) => "${a} 个设备对端 · 连接方式未知";

  static String m39(a) => "${a}+ 个设备对端";

  static String m40(a) => "${a} 秒前检测";

  static String m41(a) => "上一次超时维持 ${a} 秒";

  static String m42(a, b) => "TCP 成功 ${a}/${b}";

  static String m43(a) => "已超时 ${a} 秒";

  static String m44(a) => "${a} · VPN 未运行";

  static String m45(a) => "${a} 条";

  static String m46(a) => "已连接 · ${a} 个出口启用";

  static String m47(a) => "启动没有生效：${a}";

  static String m48(error) => "启动失败：${error}";

  static String m49(a, b) => "无入站 ${a} 秒（期间发了 ${b} 个包）";

  static String m50(a, b) => "接收 ${a} · 发送 ${b}";

  static String m51(a, b) => "正在自动重建连接…（第 ${a}/${b} 次）";

  static String m52(a) => "已加入网络 ${a}…，尚未分配到 IP";

  static String m53(label) => "暂无${label}";

  static String m54(label) => "${label}必须为数字";

  static String m55(label) => "${label} 必须在 1024 到 49151 之间";

  static String m56(count) => "${count} 秒";

  static String m57(count) => "已选择 ${count} 项";

  static String m58(name) => "已应用 ${name}";

  static String m59(error) => "应用失败：${error}";

  static String m60(name) => "已复制 ${name}";

  static String m61(name) => "当前 UI：${name}";

  static String m62(month, day) => "我的风格 ${month}-${day}";

  static String m63(error) => "删除失败：${error}";

  static String m64(name) => "删除 ${name}？";

  static String m65(name) => "已删除 ${name}";

  static String m66(error) => "下载失败：${error}";

  static String m67(error) => "导入失败（未应用）：${error}";

  static String m68(name) => "已导入并应用 ${name}";

  static String m69(error) => "读取失败：${error}";

  static String m70(count) => "已跳过 ${count} 项";

  static String m71(label) => "${label}必须为URL";

  static String m72(count) => "${count} 年前";

  static String m73(id, peers) => "网络 ${id} · 对端 ${peers} 个";

  static String m74(node, ip) => "节点 ${node} · IP ${ip}";

  static String m75(count) => "${count} 条路由";

  static String m76(id) => "已配置 ${id}，但组网已停用（ID 保留）";

  static String m77(length) => "无效：Network ID 必须是 16 位十六进制（当前 ${length} 位），未保存";

  static String m78(id) => "已保存 ${id}，重启 VPN 后生效";

  static String m79(id) => "已配置 ${id} · 开启 VPN 后生效";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("关于"),
    "accessControl": MessageLookupByLibrary.simpleMessage("访问控制"),
    "accessControlAllowDesc": MessageLookupByLibrary.simpleMessage(
      "只允许选中应用进入VPN",
    ),
    "accessControlDesc": MessageLookupByLibrary.simpleMessage("配置应用访问代理"),
    "accessControlNotAllowDesc": MessageLookupByLibrary.simpleMessage(
      "选中应用将会被排除在VPN之外",
    ),
    "accessControlSelectedCount": m0,
    "accessControlSettings": MessageLookupByLibrary.simpleMessage("访问控制设置"),
    "accessControlSwitchBlacklistTitle": MessageLookupByLibrary.simpleMessage(
      "切换为黑名单模式？",
    ),
    "accessControlSwitchModeBody": m1,
    "accessControlSwitchWhitelistTitle": MessageLookupByLibrary.simpleMessage(
      "切换为白名单模式？",
    ),
    "account": MessageLookupByLibrary.simpleMessage("账号"),
    "action": MessageLookupByLibrary.simpleMessage("操作"),
    "action_mode": MessageLookupByLibrary.simpleMessage("切换模式"),
    "action_proxy": MessageLookupByLibrary.simpleMessage("系统代理"),
    "action_start": MessageLookupByLibrary.simpleMessage("启动/停止"),
    "action_tun": MessageLookupByLibrary.simpleMessage("虚拟网卡"),
    "action_view": MessageLookupByLibrary.simpleMessage("显示/隐藏"),
    "add": MessageLookupByLibrary.simpleMessage("添加"),
    "addProfile": MessageLookupByLibrary.simpleMessage("添加配置"),
    "addProxies": MessageLookupByLibrary.simpleMessage("添加代理"),
    "addProxyGroup": MessageLookupByLibrary.simpleMessage("添加策略组"),
    "addProxyProviders": MessageLookupByLibrary.simpleMessage("添加代理集"),
    "addRule": MessageLookupByLibrary.simpleMessage("添加规则"),
    "addSsid": MessageLookupByLibrary.simpleMessage("添加SSID"),
    "addedRules": MessageLookupByLibrary.simpleMessage("附加规则"),
    "additionalParameters": MessageLookupByLibrary.simpleMessage("附加参数"),
    "address": MessageLookupByLibrary.simpleMessage("地址"),
    "addressHelp": MessageLookupByLibrary.simpleMessage("WebDAV服务器地址"),
    "addressTip": MessageLookupByLibrary.simpleMessage("请输入有效的WebDAV地址"),
    "advancedConfig": MessageLookupByLibrary.simpleMessage("进阶配置"),
    "advancedConfigDesc": MessageLookupByLibrary.simpleMessage("提供多样化配置"),
    "agree": MessageLookupByLibrary.simpleMessage("同意"),
    "allowBypass": MessageLookupByLibrary.simpleMessage("允许应用绕过VPN"),
    "allowBypassDesc": MessageLookupByLibrary.simpleMessage("开启后部分应用可绕过VPN"),
    "allowLan": MessageLookupByLibrary.simpleMessage("局域网代理"),
    "allowLanDesc": MessageLookupByLibrary.simpleMessage("允许通过局域网访问代理"),
    "app": MessageLookupByLibrary.simpleMessage("应用"),
    "appAccessControl": MessageLookupByLibrary.simpleMessage("应用访问控制"),
    "appBehavior": MessageLookupByLibrary.simpleMessage("应用行为"),
    "appBehaviorConnection": MessageLookupByLibrary.simpleMessage("连接与统计"),
    "appBehaviorDesc": MessageLookupByLibrary.simpleMessage(
      "启动与退出、界面交互、连接统计与维护更新",
    ),
    "appBehaviorDesktop": MessageLookupByLibrary.simpleMessage("桌面专属"),
    "appBehaviorInterface": MessageLookupByLibrary.simpleMessage("界面交互"),
    "appBehaviorLogs": MessageLookupByLibrary.simpleMessage("日志与诊断"),
    "appBehaviorMaintenance": MessageLookupByLibrary.simpleMessage("维护与更新"),
    "appBehaviorStartExit": MessageLookupByLibrary.simpleMessage("启动与退出"),
    "appendSystemDns": MessageLookupByLibrary.simpleMessage("追加系统DNS"),
    "appendSystemDnsTip": MessageLookupByLibrary.simpleMessage("强制为配置附加系统DNS"),
    "application": MessageLookupByLibrary.simpleMessage("应用程序"),
    "applicationDesc": MessageLookupByLibrary.simpleMessage("修改应用程序相关设置"),
    "archiveLogs": MessageLookupByLibrary.simpleMessage("上传日归档"),
    "archiveNoDays": MessageLookupByLibrary.simpleMessage("暂无可归档的分卷"),
    "archiveSelectDay": MessageLookupByLibrary.simpleMessage("选择要归档的日期"),
    "authorized": MessageLookupByLibrary.simpleMessage("已授权"),
    "auto": MessageLookupByLibrary.simpleMessage("自动"),
    "autoCheckUpdate": MessageLookupByLibrary.simpleMessage("自动检查更新"),
    "autoCheckUpdateDesc": MessageLookupByLibrary.simpleMessage("应用启动时自动检查更新"),
    "autoCloseConnections": MessageLookupByLibrary.simpleMessage("自动关闭连接"),
    "autoCloseConnectionsDesc": MessageLookupByLibrary.simpleMessage(
      "切换节点后自动关闭连接",
    ),
    "autoLaunch": MessageLookupByLibrary.simpleMessage("自启动"),
    "autoLaunchDesc": MessageLookupByLibrary.simpleMessage("跟随系统自启动"),
    "autoRun": MessageLookupByLibrary.simpleMessage("自动运行"),
    "autoRunDesc": MessageLookupByLibrary.simpleMessage("应用打开时自动运行"),
    "autoSetSystemDns": MessageLookupByLibrary.simpleMessage("自动设置系统DNS"),
    "autoUpdate": MessageLookupByLibrary.simpleMessage("自动更新"),
    "autoUpdateInterval": MessageLookupByLibrary.simpleMessage("自动更新间隔（分钟）"),
    "autoUpload": MessageLookupByLibrary.simpleMessage("自动上传"),
    "backup": MessageLookupByLibrary.simpleMessage("备份"),
    "backupAndRestore": MessageLookupByLibrary.simpleMessage("备份与恢复"),
    "backupAndRestoreDesc": MessageLookupByLibrary.simpleMessage(
      "通过WebDAV或者文件同步数据",
    ),
    "backupSuccess": MessageLookupByLibrary.simpleMessage("备份成功"),
    "basicConfig": MessageLookupByLibrary.simpleMessage("基本配置"),
    "basicConfigDesc": MessageLookupByLibrary.simpleMessage("全局修改基本配置"),
    "basicInfo": MessageLookupByLibrary.simpleMessage("基础信息"),
    "basicStrategy": MessageLookupByLibrary.simpleMessage("基础策略"),
    "batteryOptimizationDesc": MessageLookupByLibrary.simpleMessage(
      "为保证后台运行，请关闭本应用的电池优化。点击前往设置。",
    ),
    "batteryOptimizationStatusTip": MessageLookupByLibrary.simpleMessage(
      "受系统影响，不代表一定准确",
    ),
    "bind": MessageLookupByLibrary.simpleMessage("绑定"),
    "blacklistMode": MessageLookupByLibrary.simpleMessage("黑名单模式"),
    "bypassDomain": MessageLookupByLibrary.simpleMessage("排除域名"),
    "bypassDomainDesc": MessageLookupByLibrary.simpleMessage("仅在系统代理启用时生效"),
    "cacheCorrupt": MessageLookupByLibrary.simpleMessage("缓存已损坏，是否清空？"),
    "cancel": MessageLookupByLibrary.simpleMessage("取消"),
    "cancelSelectAll": MessageLookupByLibrary.simpleMessage("取消全选"),
    "checkUpdate": MessageLookupByLibrary.simpleMessage("检查更新"),
    "checkUpdateError": MessageLookupByLibrary.simpleMessage("当前应用已经是最新版了"),
    "clearData": MessageLookupByLibrary.simpleMessage("清除数据"),
    "clearLogs": MessageLookupByLibrary.simpleMessage("清空日志"),
    "clearSelection": MessageLookupByLibrary.simpleMessage("清空"),
    "clipboardExport": MessageLookupByLibrary.simpleMessage("导出剪贴板"),
    "clipboardImport": MessageLookupByLibrary.simpleMessage("剪贴板导入"),
    "color": MessageLookupByLibrary.simpleMessage("颜色"),
    "colorSchemes": MessageLookupByLibrary.simpleMessage("配色方案"),
    "columns": MessageLookupByLibrary.simpleMessage("列数"),
    "compatible": MessageLookupByLibrary.simpleMessage("兼容模式"),
    "configDataDetected": MessageLookupByLibrary.simpleMessage("检测到配置中存在数据"),
    "confirm": MessageLookupByLibrary.simpleMessage("确定"),
    "confirmClearAllData": MessageLookupByLibrary.simpleMessage("确定要清除所有数据？"),
    "confirmDeleteProxyGroup": MessageLookupByLibrary.simpleMessage(
      "确定要删除当前策略组吗？",
    ),
    "confirmExitWindow": MessageLookupByLibrary.simpleMessage("确定要退出当前窗口吗?"),
    "confirmForceCrashCore": MessageLookupByLibrary.simpleMessage("确定要强制崩溃核心？"),
    "confirmOverwriteTip": MessageLookupByLibrary.simpleMessage("确定后将会覆盖已有数据"),
    "connected": MessageLookupByLibrary.simpleMessage("已连接"),
    "connecting": MessageLookupByLibrary.simpleMessage("连接中..."),
    "connection": MessageLookupByLibrary.simpleMessage("连接"),
    "connections": MessageLookupByLibrary.simpleMessage("连接"),
    "connectionsDesc": MessageLookupByLibrary.simpleMessage("查看当前连接数据"),
    "connectivity": MessageLookupByLibrary.simpleMessage("连通性："),
    "content": MessageLookupByLibrary.simpleMessage("内容"),
    "contentNotEmpty": MessageLookupByLibrary.simpleMessage("内容不能为空"),
    "contentScheme": MessageLookupByLibrary.simpleMessage("内容主题"),
    "controlGlobalAddedRules": MessageLookupByLibrary.simpleMessage("控制全局附加规则"),
    "copied": MessageLookupByLibrary.simpleMessage("已复制"),
    "copy": MessageLookupByLibrary.simpleMessage("复制"),
    "copyAll": MessageLookupByLibrary.simpleMessage("复制全部"),
    "copyEnvVar": MessageLookupByLibrary.simpleMessage("复制环境变量"),
    "copyLink": MessageLookupByLibrary.simpleMessage("复制链接"),
    "copySuccess": MessageLookupByLibrary.simpleMessage("复制成功"),
    "core": MessageLookupByLibrary.simpleMessage("内核"),
    "coreStatus": MessageLookupByLibrary.simpleMessage("核心状态"),
    "country": MessageLookupByLibrary.simpleMessage("区域"),
    "crashDetected": MessageLookupByLibrary.simpleMessage("检测到崩溃"),
    "crashDetectedTip": MessageLookupByLibrary.simpleMessage(
      "检测到应用上次运行发生崩溃。为避免重复崩溃，已清除当前配置选择，并跳过本次自动配置。",
    ),
    "crashDiagnostics": MessageLookupByLibrary.simpleMessage("崩溃诊断"),
    "crashDiagnosticsDesc": MessageLookupByLibrary.simpleMessage(
      "崩溃分析开关、导出崩溃日志",
    ),
    "crashLog": MessageLookupByLibrary.simpleMessage("崩溃日志"),
    "crashLogCopied": m2,
    "crashLogFiles": m3,
    "crashLogLength": m4,
    "crashLogLocation": m5,
    "crashTest": MessageLookupByLibrary.simpleMessage("崩溃测试"),
    "crashlytics": MessageLookupByLibrary.simpleMessage("崩溃分析"),
    "crashlyticsTip": MessageLookupByLibrary.simpleMessage(
      "开启后，应用崩溃时自动上传不包含敏感信息的崩溃日志",
    ),
    "create": MessageLookupByLibrary.simpleMessage("创建"),
    "createProfile": MessageLookupByLibrary.simpleMessage("创建配置"),
    "creationTime": MessageLookupByLibrary.simpleMessage("创建时间"),
    "custom": MessageLookupByLibrary.simpleMessage("自定义"),
    "cut": MessageLookupByLibrary.simpleMessage("剪切"),
    "dark": MessageLookupByLibrary.simpleMessage("深色"),
    "dashboard": MessageLookupByLibrary.simpleMessage("仪表盘"),
    "dataChangedSave": MessageLookupByLibrary.simpleMessage("检测到数据有更改，是否保存"),
    "dataCollectionContent": MessageLookupByLibrary.simpleMessage(
      "本应用使用 Firebase Crashlytics 收集崩溃信息以改进应用稳定性。\n收集的数据包括设备信息和崩溃详情，不包含个人敏感数据。\n您可以在设置中关闭此功能。",
    ),
    "dataCollectionTip": MessageLookupByLibrary.simpleMessage("数据收集说明"),
    "dayArchiveUpload": MessageLookupByLibrary.simpleMessage("日包上传"),
    "daysAgo": m6,
    "defaultNameserver": MessageLookupByLibrary.simpleMessage("默认域名服务器"),
    "defaultNameserverDesc": MessageLookupByLibrary.simpleMessage("用于解析DNS服务器"),
    "defaultText": MessageLookupByLibrary.simpleMessage("默认"),
    "delay": MessageLookupByLibrary.simpleMessage("延迟"),
    "delayTest": MessageLookupByLibrary.simpleMessage("延迟测试"),
    "delete": MessageLookupByLibrary.simpleMessage("删除"),
    "deleteAllLogs": MessageLookupByLibrary.simpleMessage("删除本地全部日志"),
    "deleteAllLogsConfirm": MessageLookupByLibrary.simpleMessage(
      "将删除旧滚动日志、12 小时分卷与归档，且不可恢复。删除后仍会记录新日志。",
    ),
    "deleteMultipTip": m7,
    "deleteTip": m8,
    "desc": MessageLookupByLibrary.simpleMessage(
      "基于ClashMeta的多平台代理客户端，简单易用，开源无广告。",
    ),
    "destination": MessageLookupByLibrary.simpleMessage("目标地址"),
    "destinationGeoIP": MessageLookupByLibrary.simpleMessage("目标地理定位"),
    "destinationIPASN": MessageLookupByLibrary.simpleMessage("目标IP ASN"),
    "details": m9,
    "detectionTip": MessageLookupByLibrary.simpleMessage("依赖第三方api，仅供参考"),
    "developerMode": MessageLookupByLibrary.simpleMessage("开发者模式"),
    "developerModeEnableTip": MessageLookupByLibrary.simpleMessage("开发者模式已启用。"),
    "direct": MessageLookupByLibrary.simpleMessage("直连"),
    "disableUDP": MessageLookupByLibrary.simpleMessage("禁用UDP"),
    "discard": MessageLookupByLibrary.simpleMessage("不保存"),
    "disclaimer": MessageLookupByLibrary.simpleMessage("免责声明"),
    "disclaimerDesc": MessageLookupByLibrary.simpleMessage(
      "本软件仅供学习交流、科研等非商业性质的用途，严禁将本软件用于商业目的。如有任何商业行为，均与本软件无关。",
    ),
    "disconnected": MessageLookupByLibrary.simpleMessage("已断开"),
    "discoverNewVersion": MessageLookupByLibrary.simpleMessage("发现新版本"),
    "dnsDesc": MessageLookupByLibrary.simpleMessage("更新DNS相关设置"),
    "dnsEntryDesc": MessageLookupByLibrary.simpleMessage("域名解析、服务器与分流规则"),
    "dnsGuard": MessageLookupByLibrary.simpleMessage("DNS 守护"),
    "dnsGuardDesc": MessageLookupByLibrary.simpleMessage(
      "只让明确已知的境外域名走境外解析，其余一律国内解析（开启时覆盖订阅的DNS配置）",
    ),
    "dnsHijacking": MessageLookupByLibrary.simpleMessage("DNS劫持"),
    "dnsMode": MessageLookupByLibrary.simpleMessage("DNS模式"),
    "dnsSectionBasics": MessageLookupByLibrary.simpleMessage("基础行为"),
    "dnsSectionHosts": MessageLookupByLibrary.simpleMessage("主机与系统 DNS"),
    "dnsSectionMode": MessageLookupByLibrary.simpleMessage("模式"),
    "dnsSectionServers": MessageLookupByLibrary.simpleMessage("服务器"),
    "dnsSectionSwitch": MessageLookupByLibrary.simpleMessage("开关与策略"),
    "dnsTitle": MessageLookupByLibrary.simpleMessage("DNS"),
    "doYouWantToPass": MessageLookupByLibrary.simpleMessage("是否要通过"),
    "domain": MessageLookupByLibrary.simpleMessage("域名"),
    "download": MessageLookupByLibrary.simpleMessage("下载"),
    "edit": MessageLookupByLibrary.simpleMessage("编辑"),
    "editGlobalRules": MessageLookupByLibrary.simpleMessage("编辑全局规则"),
    "editProxy": MessageLookupByLibrary.simpleMessage("编辑代理"),
    "editProxyGroup": MessageLookupByLibrary.simpleMessage("编辑策略组"),
    "editRule": MessageLookupByLibrary.simpleMessage("编辑规则"),
    "editSsid": MessageLookupByLibrary.simpleMessage("编辑SSID"),
    "effectHotReload": MessageLookupByLibrary.simpleMessage("即时生效"),
    "effectNextProfileApply": MessageLookupByLibrary.simpleMessage(
      "下次应用配置或重启 VPN 后生效",
    ),
    "effectNextVpnStart": MessageLookupByLibrary.simpleMessage("下次连接 VPN 生效"),
    "effectRestartVpn": MessageLookupByLibrary.simpleMessage("重启 VPN 后生效"),
    "emptyTip": m10,
    "en": MessageLookupByLibrary.simpleMessage("英语"),
    "entries": MessageLookupByLibrary.simpleMessage("个条目"),
    "entriesCount": m11,
    "exclude": MessageLookupByLibrary.simpleMessage("从最近任务中隐藏"),
    "excludeDesc": MessageLookupByLibrary.simpleMessage("应用在后台时,从最近任务中隐藏应用"),
    "excludeProxyFilter": MessageLookupByLibrary.simpleMessage("排除节点过滤器"),
    "excludeSsids": MessageLookupByLibrary.simpleMessage("排除SSIDs"),
    "excludeSsidsDesc": MessageLookupByLibrary.simpleMessage(
      "连接到被排除SSID的WIFI时，将会自动切换应用运行状态",
    ),
    "excludeType": MessageLookupByLibrary.simpleMessage("排除类型"),
    "existsTip": m12,
    "exit": MessageLookupByLibrary.simpleMessage("退出"),
    "expand": MessageLookupByLibrary.simpleMessage("标准"),
    "expectedStatus": MessageLookupByLibrary.simpleMessage("预期状态"),
    "exportCrashLog": MessageLookupByLibrary.simpleMessage("导出崩溃日志"),
    "exportCrashLogDesc": MessageLookupByLibrary.simpleMessage(
      "查看/复制本地崩溃日志，便于反馈问题",
    ),
    "exportFile": MessageLookupByLibrary.simpleMessage("导出文件"),
    "exportLogs": MessageLookupByLibrary.simpleMessage("导出日志"),
    "exportSuccess": MessageLookupByLibrary.simpleMessage("导出成功"),
    "exportText": MessageLookupByLibrary.simpleMessage("导出"),
    "expressiveScheme": MessageLookupByLibrary.simpleMessage("表现力"),
    "externalController": MessageLookupByLibrary.simpleMessage("外部控制器"),
    "externalControllerDesc": MessageLookupByLibrary.simpleMessage(
      "开启后将可以通过9090端口控制Clash内核",
    ),
    "externalFetch": MessageLookupByLibrary.simpleMessage("外部获取"),
    "externalLink": MessageLookupByLibrary.simpleMessage("外部链接"),
    "fakeipFilter": MessageLookupByLibrary.simpleMessage("Fakeip过滤"),
    "fakeipRange": MessageLookupByLibrary.simpleMessage("Fakeip范围"),
    "fallback": MessageLookupByLibrary.simpleMessage("Fallback"),
    "fallbackDesc": MessageLookupByLibrary.simpleMessage("一般情况下使用境外DNS"),
    "fallbackFilter": MessageLookupByLibrary.simpleMessage("Fallback过滤"),
    "fidelityScheme": MessageLookupByLibrary.simpleMessage("高保真"),
    "file": MessageLookupByLibrary.simpleMessage("文件"),
    "fileDesc": MessageLookupByLibrary.simpleMessage("直接上传配置文件"),
    "fileIsUpdate": MessageLookupByLibrary.simpleMessage("文件有修改，是否保存修改"),
    "findProcessMode": MessageLookupByLibrary.simpleMessage("查找进程"),
    "findProcessModeDesc": MessageLookupByLibrary.simpleMessage("开启后会有一定性能损耗"),
    "fontFamily": MessageLookupByLibrary.simpleMessage("字体"),
    "forceRestartCoreTip": MessageLookupByLibrary.simpleMessage("您确定要强制重启核心吗？"),
    "fruitSaladScheme": MessageLookupByLibrary.simpleMessage("果缤纷"),
    "general": MessageLookupByLibrary.simpleMessage("常规"),
    "geoAutoUpdate": MessageLookupByLibrary.simpleMessage("自动更新"),
    "geoAutoUpdateInterval": MessageLookupByLibrary.simpleMessage("自动更新间隔"),
    "geoAutoUpdateIntervalTip": MessageLookupByLibrary.simpleMessage(
      "自动更新间隔必须大于0",
    ),
    "geoOptions": MessageLookupByLibrary.simpleMessage("Geo 选项"),
    "geoResources": MessageLookupByLibrary.simpleMessage("Geo 资源"),
    "geoSkipped": m13,
    "geoUpdated": m14,
    "geoUpdating": m15,
    "geodataLoader": MessageLookupByLibrary.simpleMessage("Geo低内存模式"),
    "geodataLoaderDesc": MessageLookupByLibrary.simpleMessage("开启将使用Geo低内存加载器"),
    "geoipCode": MessageLookupByLibrary.simpleMessage("Geoip代码"),
    "global": MessageLookupByLibrary.simpleMessage("全局"),
    "go": MessageLookupByLibrary.simpleMessage("前往"),
    "goDownload": MessageLookupByLibrary.simpleMessage("前往下载"),
    "goToConfigureScript": MessageLookupByLibrary.simpleMessage("前往配置脚本"),
    "hasCacheChange": MessageLookupByLibrary.simpleMessage("是否缓存修改"),
    "helperCorruptTip": MessageLookupByLibrary.simpleMessage(
      "Helper 服务不可用，无法启用 TUN 模式，请重新安装 FlClash。",
    ),
    "hideFromList": MessageLookupByLibrary.simpleMessage("从列表中隐藏"),
    "host": MessageLookupByLibrary.simpleMessage("主机"),
    "hostsDesc": MessageLookupByLibrary.simpleMessage("追加Hosts"),
    "hotkeyConflict": MessageLookupByLibrary.simpleMessage("快捷键冲突"),
    "hotkeyManagement": MessageLookupByLibrary.simpleMessage("快捷键管理"),
    "hotkeyManagementDesc": MessageLookupByLibrary.simpleMessage("使用键盘控制应用程序"),
    "hours": MessageLookupByLibrary.simpleMessage("小时"),
    "hoursAgo": m16,
    "hoursCount": m17,
    "icon": MessageLookupByLibrary.simpleMessage("图片"),
    "iconRecords": MessageLookupByLibrary.simpleMessage("图标记录"),
    "iconStyle": MessageLookupByLibrary.simpleMessage("图标样式"),
    "iconUrl": MessageLookupByLibrary.simpleMessage("图标链接"),
    "ignoreBatteryOptimization": MessageLookupByLibrary.simpleMessage("忽略电池优化"),
    "import": MessageLookupByLibrary.simpleMessage("导入"),
    "importFile": MessageLookupByLibrary.simpleMessage("通过文件导入"),
    "importFromURL": MessageLookupByLibrary.simpleMessage("从URL导入"),
    "importUrl": MessageLookupByLibrary.simpleMessage("通过URL导入"),
    "includeAllProxies": MessageLookupByLibrary.simpleMessage("包含所有代理"),
    "includeAllProxiesTip": MessageLookupByLibrary.simpleMessage(
      "引入不包含策略组的所有代理，可在下方额外添加策略组",
    ),
    "includeAllProxyProviders": MessageLookupByLibrary.simpleMessage("包含所有代理集"),
    "includeAllProxyProvidersTip": MessageLookupByLibrary.simpleMessage(
      "开启后将覆盖引入的代理集",
    ),
    "infiniteTime": MessageLookupByLibrary.simpleMessage("长期有效"),
    "init": MessageLookupByLibrary.simpleMessage("初始化"),
    "inputCorrectHotkey": MessageLookupByLibrary.simpleMessage("请输入正确的快捷键"),
    "inputProxyGroupName": MessageLookupByLibrary.simpleMessage("输入策略组名称"),
    "inputRuleContent": MessageLookupByLibrary.simpleMessage("输入规则内容"),
    "intelligentSelected": MessageLookupByLibrary.simpleMessage("智能选择"),
    "internet": MessageLookupByLibrary.simpleMessage("互联网"),
    "interval": MessageLookupByLibrary.simpleMessage("间隔"),
    "intranetIP": MessageLookupByLibrary.simpleMessage("内网 IP"),
    "invalidBackupFile": MessageLookupByLibrary.simpleMessage("无效备份文件"),
    "invalidPolicy": m18,
    "invalidProxy": m19,
    "invalidProxyProvider": m20,
    "invalidSubRule": m21,
    "ipcidr": MessageLookupByLibrary.simpleMessage("IP/掩码"),
    "ipv6Desc": MessageLookupByLibrary.simpleMessage("开启后将可以接收IPv6流量"),
    "ipv6InboundDesc": MessageLookupByLibrary.simpleMessage("允许IPv6入站"),
    "ja": MessageLookupByLibrary.simpleMessage("日语"),
    "justNow": MessageLookupByLibrary.simpleMessage("刚刚"),
    "keepAliveIntervalDesc": MessageLookupByLibrary.simpleMessage("TCP保持活动间隔"),
    "key": MessageLookupByLibrary.simpleMessage("键"),
    "language": MessageLookupByLibrary.simpleMessage("语言"),
    "lastDelivery": m22,
    "lastDeliveryError": m23,
    "lastDeliveryFailed": m24,
    "layout": MessageLookupByLibrary.simpleMessage("布局"),
    "light": MessageLookupByLibrary.simpleMessage("浅色"),
    "list": MessageLookupByLibrary.simpleMessage("列表"),
    "listen": MessageLookupByLibrary.simpleMessage("监听"),
    "loadTest": MessageLookupByLibrary.simpleMessage("加载测试"),
    "loading": MessageLookupByLibrary.simpleMessage("加载中..."),
    "local": MessageLookupByLibrary.simpleMessage("本地"),
    "localBackupDesc": MessageLookupByLibrary.simpleMessage("备份数据到本地"),
    "locationPermission": MessageLookupByLibrary.simpleMessage("位置权限"),
    "locationPermissionDeniedMessage": MessageLookupByLibrary.simpleMessage(
      "位置权限已被拒绝，无法获取当前 Wi-Fi 名称。请前往系统设置手动开启位置权限。",
    ),
    "locationPermissionDesc": MessageLookupByLibrary.simpleMessage(
      "根据系统要求，获取Wi-Fi名称需要您授予位置权限。",
    ),
    "locationPermissionGuide": m25,
    "locationPermissionRequired": MessageLookupByLibrary.simpleMessage(
      "需要位置权限",
    ),
    "log": MessageLookupByLibrary.simpleMessage("日志"),
    "logAutoUpload": MessageLookupByLibrary.simpleMessage("自动上传日志"),
    "logAutoUploadDesc": MessageLookupByLibrary.simpleMessage(
      "默认关闭。开启且已绑定 WebDAV 时，每天把上一整天的日包自动上传（失败 30 分钟后重试）",
    ),
    "logCapacity": MessageLookupByLibrary.simpleMessage("日志容量"),
    "logCapacityCoverage": m26,
    "logCapacityExceeded": MessageLookupByLibrary.simpleMessage(
      "超出上限：下次归档会删最旧日包",
    ),
    "logCapacityLimit": MessageLookupByLibrary.simpleMessage("日志容量上限"),
    "logCapacityLimitDesc": MessageLookupByLibrary.simpleMessage(
      "容量是唯一会删数据的原因：超出上限时删最旧的日包（先删最旧整天，不按天数硬删）。改了立刻保存，但当前已打开的网络仍按旧上限，下次连接 VPN 才生效。",
    ),
    "logCapacityUnavailable": MessageLookupByLibrary.simpleMessage("统计暂不可用"),
    "logCapacityUsage": m27,
    "logDeleteAllConfirmDetail": MessageLookupByLibrary.simpleMessage(
      "将删除：\n· 滚动日志（zt-events.log 及 .1 历史档）\n· 12 小时分卷（logs/live）\n· 日归档（logs/archive）\n· 导出包（logs/export）\n\n不可恢复。导出游标一并清零；删除后仍会继续记录新日志。",
    ),
    "logLevel": MessageLookupByLibrary.simpleMessage("日志等级"),
    "logSectionCapacityUpload": MessageLookupByLibrary.simpleMessage("容量与上传"),
    "logSectionCapture": MessageLookupByLibrary.simpleMessage("采集"),
    "logSettings": MessageLookupByLibrary.simpleMessage("日志设置"),
    "logSharedToSystem": m28,
    "logVerbosity": MessageLookupByLibrary.simpleMessage("详细日志"),
    "logVerbosityDesc": MessageLookupByLibrary.simpleMessage(
      "默认关闭。开启后额外记录每一条发送失败（端点 + errno），用于回答“为什么失败”；占用会更大。下次连接 VPN 生效。",
    ),
    "logcat": MessageLookupByLibrary.simpleMessage("日志捕获"),
    "logcatDesc": MessageLookupByLibrary.simpleMessage("关闭后停止采集日志（日志入口仍保留）"),
    "logs": MessageLookupByLibrary.simpleMessage("日志"),
    "logsCenter": MessageLookupByLibrary.simpleMessage("日志中心"),
    "logsCenterDesc": MessageLookupByLibrary.simpleMessage(
      "查看、导出与上传日志，采集与容量设置",
    ),
    "logsDesc": MessageLookupByLibrary.simpleMessage("日志捕获记录"),
    "logsTest": MessageLookupByLibrary.simpleMessage("日志测试"),
    "loopback": MessageLookupByLibrary.simpleMessage("回环解锁工具"),
    "loopbackDesc": MessageLookupByLibrary.simpleMessage("用于UWP回环解锁"),
    "loose": MessageLookupByLibrary.simpleMessage("宽松"),
    "matchSourceIp": MessageLookupByLibrary.simpleMessage("匹配来源IP"),
    "maxFailedTimes": MessageLookupByLibrary.simpleMessage("最大失败次数"),
    "memoryInfo": MessageLookupByLibrary.simpleMessage("内存信息"),
    "messageTest": MessageLookupByLibrary.simpleMessage("消息测试"),
    "messageTestTip": MessageLookupByLibrary.simpleMessage("这是一条消息。"),
    "min": MessageLookupByLibrary.simpleMessage("最小"),
    "minimizeOnExit": MessageLookupByLibrary.simpleMessage("退出时最小化"),
    "minimizeOnExitDesc": MessageLookupByLibrary.simpleMessage("修改系统默认退出事件"),
    "minutesAgo": m29,
    "mixedPort": MessageLookupByLibrary.simpleMessage("混合端口"),
    "mode": MessageLookupByLibrary.simpleMessage("模式"),
    "monochromeScheme": MessageLookupByLibrary.simpleMessage("单色"),
    "monthsAgo": m30,
    "more": MessageLookupByLibrary.simpleMessage("更多"),
    "name": MessageLookupByLibrary.simpleMessage("名称"),
    "nameserver": MessageLookupByLibrary.simpleMessage("域名服务器"),
    "nameserverDesc": MessageLookupByLibrary.simpleMessage("用于解析域名"),
    "nameserverPolicy": MessageLookupByLibrary.simpleMessage("域名服务器策略"),
    "nameserverPolicyDesc": MessageLookupByLibrary.simpleMessage("指定对应域名服务器策略"),
    "network": MessageLookupByLibrary.simpleMessage("网络"),
    "networkAddProbe": MessageLookupByLibrary.simpleMessage("添加探测目标"),
    "networkAppVersion": MessageLookupByLibrary.simpleMessage("App 版本"),
    "networkChangeTakesEffectNextStart": MessageLookupByLibrary.simpleMessage(
      "改动在下次启动 VPN 时生效",
    ),
    "networkCheckedAgo": m31,
    "networkConfig": MessageLookupByLibrary.simpleMessage("网络配置"),
    "networkConfigDesc": MessageLookupByLibrary.simpleMessage(
      "VPN 接管、路由、端口、连接行为与资源",
    ),
    "networkDesc": MessageLookupByLibrary.simpleMessage("修改网络相关设置"),
    "networkDetection": MessageLookupByLibrary.simpleMessage("网络检测"),
    "networkDiagnostics": MessageLookupByLibrary.simpleMessage("诊断详情"),
    "networkDirect": MessageLookupByLibrary.simpleMessage("直连"),
    "networkException": MessageLookupByLibrary.simpleMessage("网络异常，请检查连接后重试"),
    "networkExitTakesEffectLater": MessageLookupByLibrary.simpleMessage(
      "重启 VPN 后生效",
    ),
    "networkExits": MessageLookupByLibrary.simpleMessage("出口"),
    "networkIntentKept": MessageLookupByLibrary.simpleMessage(
      "偏好已保留，开启 VPN 后生效",
    ),
    "networkLastError": MessageLookupByLibrary.simpleMessage("最近错误"),
    "networkLinkDown": MessageLookupByLibrary.simpleMessage("链路异常"),
    "networkLiveData": MessageLookupByLibrary.simpleMessage("真实数据"),
    "networkManagedRoutes": MessageLookupByLibrary.simpleMessage("管理路由"),
    "networkMixedPort": m32,
    "networkNoExitEnabled": MessageLookupByLibrary.simpleMessage(
      "请先启用至少一个出口，再开启 VPN",
    ),
    "networkNoPeers": MessageLookupByLibrary.simpleMessage("暂无对端"),
    "networkNoProbeTargets": MessageLookupByLibrary.simpleMessage("还没有探测目标。"),
    "networkNotChecked": MessageLookupByLibrary.simpleMessage("未检测"),
    "networkNotEnabled": MessageLookupByLibrary.simpleMessage("未启用"),
    "networkObservationGap": MessageLookupByLibrary.simpleMessage("观测中断"),
    "networkObservationGapValue": m33,
    "networkPeerPaths": m34,
    "networkPeerStale": m35,
    "networkPeers": MessageLookupByLibrary.simpleMessage("对端连接"),
    "networkPeersDevices": m36,
    "networkPeersEmptyDetail": MessageLookupByLibrary.simpleMessage(
      "暂无对端（ZeroTier 对端为懒建立，无流量时无记录）",
    ),
    "networkPeersSummary": m37,
    "networkPeersSummaryUnknown": m38,
    "networkPeersTruncated": m39,
    "networkProbeAgoSeconds": m40,
    "networkProbeHint": MessageLookupByLibrary.simpleMessage(
      "添加一个地址后，这里会显示它是否从本机可达。",
    ),
    "networkProbeInvalidPort": MessageLookupByLibrary.simpleMessage(
      "端口必须在 1-65535 之间",
    ),
    "networkProbeIpOnly": MessageLookupByLibrary.simpleMessage(
      "仅支持 IP 地址（不解析域名）",
    ),
    "networkProbeLastOutage": m41,
    "networkProbeOk": MessageLookupByLibrary.simpleMessage("成功"),
    "networkProbeRate": m42,
    "networkProbeTimedOutFor": m43,
    "networkProbeTimeout": MessageLookupByLibrary.simpleMessage("超时"),
    "networkProbeZtNotRunning": MessageLookupByLibrary.simpleMessage(
      "组网未运行 · 未探测",
    ),
    "networkProbes": MessageLookupByLibrary.simpleMessage("连通性探测"),
    "networkPrototypeAction": MessageLookupByLibrary.simpleMessage(
      "静态原型：此操作尚未接入",
    ),
    "networkPrototypeBanner": MessageLookupByLibrary.simpleMessage(
      "静态原型 · 数据为模拟，用于确认布局与状态语义",
    ),
    "networkPrototypeSwitch": MessageLookupByLibrary.simpleMessage("调试：切换原型状态"),
    "networkProxy": MessageLookupByLibrary.simpleMessage("公网代理"),
    "networkProxyLifecycleNote": MessageLookupByLibrary.simpleMessage(
      "需要底层内核生命周期改造",
    ),
    "networkReasonVpnOff": m44,
    "networkRecoveryFailed": MessageLookupByLibrary.simpleMessage("主动验证未通过"),
    "networkRecoveryInconclusive": MessageLookupByLibrary.simpleMessage(
      "暂无足够证据验证",
    ),
    "networkRecoveryPending": MessageLookupByLibrary.simpleMessage("正在验证恢复"),
    "networkRecoveryRecovered": MessageLookupByLibrary.simpleMessage(
      "已观察到入站数据",
    ),
    "networkRecoveryState": MessageLookupByLibrary.simpleMessage("链路恢复"),
    "networkRelay": MessageLookupByLibrary.simpleMessage("中继"),
    "networkRetest": MessageLookupByLibrary.simpleMessage("重测"),
    "networkRouteCount": m45,
    "networkRunning": MessageLookupByLibrary.simpleMessage("运行中"),
    "networkSectionConnection": MessageLookupByLibrary.simpleMessage("连接行为"),
    "networkSectionControl": MessageLookupByLibrary.simpleMessage("控制接口"),
    "networkSectionData": MessageLookupByLibrary.simpleMessage("数据与资源"),
    "networkSectionIdentity": MessageLookupByLibrary.simpleMessage("标识与协议"),
    "networkSectionLocalPorts": MessageLookupByLibrary.simpleMessage("本地端口"),
    "networkSectionProxy": MessageLookupByLibrary.simpleMessage("接管与代理"),
    "networkSectionRouteStack": MessageLookupByLibrary.simpleMessage("路由与栈"),
    "networkSelfHeal": MessageLookupByLibrary.simpleMessage("自愈次数"),
    "networkServiceConnected": m46,
    "networkServiceNotEffective": m47,
    "networkServiceNotEffectiveNoReason": MessageLookupByLibrary.simpleMessage(
      "请重试或查看日志",
    ),
    "networkServiceOff": MessageLookupByLibrary.simpleMessage(
      "未运行 · 开启后按保存的偏好启动出口",
    ),
    "networkSocketGen": MessageLookupByLibrary.simpleMessage("socket 世代"),
    "networkSpeed": MessageLookupByLibrary.simpleMessage("网络速度"),
    "networkStartFailed": MessageLookupByLibrary.simpleMessage("启动失败"),
    "networkStartFailedWithError": m48,
    "networkStarting": MessageLookupByLibrary.simpleMessage("启动中"),
    "networkStopped": MessageLookupByLibrary.simpleMessage("已停止"),
    "networkType": MessageLookupByLibrary.simpleMessage("网络类型"),
    "networkUdpPort": MessageLookupByLibrary.simpleMessage("UDP 端口"),
    "networkUnreachable": MessageLookupByLibrary.simpleMessage("网络不通或超时"),
    "networkVirtualNetwork": MessageLookupByLibrary.simpleMessage("虚拟组网"),
    "networkVpnNotRunning": MessageLookupByLibrary.simpleMessage("VPN 未运行"),
    "networkVpnService": MessageLookupByLibrary.simpleMessage("VPN 服务"),
    "networkWaitingConfig": MessageLookupByLibrary.simpleMessage("等待配置"),
    "networkZtDisabledLine": MessageLookupByLibrary.simpleMessage(
      "已在设置中关闭 · 私网设备不可访问",
    ),
    "networkZtHealExhausted": MessageLookupByLibrary.simpleMessage(
      "自愈次数已用尽，请关闭再重新开启 VPN",
    ),
    "networkZtLinkStalled": m49,
    "networkZtRates": m50,
    "networkZtRebuilding": m51,
    "networkZtStarting": MessageLookupByLibrary.simpleMessage("正在连接网络…"),
    "networkZtWaitingHint": MessageLookupByLibrary.simpleMessage(
      "如果持续超过 1 分钟，请在 ZeroTier Central 确认该节点是否已授权",
    ),
    "networkZtWaitingIp": m52,
    "neutralScheme": MessageLookupByLibrary.simpleMessage("中性"),
    "noData": MessageLookupByLibrary.simpleMessage("暂无数据"),
    "noHotKey": MessageLookupByLibrary.simpleMessage("暂无快捷键"),
    "noInfo": MessageLookupByLibrary.simpleMessage("暂无信息"),
    "noLongerRemind": MessageLookupByLibrary.simpleMessage("不再提示"),
    "noNetwork": MessageLookupByLibrary.simpleMessage("无网络"),
    "noNetworkApp": MessageLookupByLibrary.simpleMessage("无网络应用"),
    "noRecords": MessageLookupByLibrary.simpleMessage("暂无记录"),
    "noResolve": MessageLookupByLibrary.simpleMessage("不解析IP"),
    "noResolveHostname": MessageLookupByLibrary.simpleMessage("不解析主机名"),
    "none": MessageLookupByLibrary.simpleMessage("无"),
    "notSelectedTip": MessageLookupByLibrary.simpleMessage("当前代理组无法选中"),
    "nullProfileDesc": MessageLookupByLibrary.simpleMessage("没有配置文件,请先添加配置文件"),
    "nullTip": m53,
    "numberTip": m54,
    "onDemand": MessageLookupByLibrary.simpleMessage("按需运行"),
    "onDemandDesc": MessageLookupByLibrary.simpleMessage("配置程序特定场景运行状态"),
    "onlyIcon": MessageLookupByLibrary.simpleMessage("仅图标"),
    "onlyStatisticsProxy": MessageLookupByLibrary.simpleMessage("仅统计代理"),
    "onlyStatisticsProxyDesc": MessageLookupByLibrary.simpleMessage(
      "开启后，将只统计代理流量",
    ),
    "optional": MessageLookupByLibrary.simpleMessage("可选"),
    "options": MessageLookupByLibrary.simpleMessage("选项"),
    "other": MessageLookupByLibrary.simpleMessage("其他"),
    "otherContributors": MessageLookupByLibrary.simpleMessage("其他贡献者"),
    "outboundMode": MessageLookupByLibrary.simpleMessage("出站模式"),
    "override": MessageLookupByLibrary.simpleMessage("覆写"),
    "overrideDns": MessageLookupByLibrary.simpleMessage("覆写DNS"),
    "overrideDnsDesc": MessageLookupByLibrary.simpleMessage("开启后将覆盖配置中的DNS选项"),
    "overrideMode": MessageLookupByLibrary.simpleMessage("覆写模式"),
    "overrideScript": MessageLookupByLibrary.simpleMessage("覆写脚本"),
    "overwriteTypeCustom": MessageLookupByLibrary.simpleMessage("自定义"),
    "overwriteTypeCustomDesc": MessageLookupByLibrary.simpleMessage(
      "自定义模式，支持完全自定义修改代理组以及规则",
    ),
    "palette": MessageLookupByLibrary.simpleMessage("调色板"),
    "password": MessageLookupByLibrary.simpleMessage("密码"),
    "paste": MessageLookupByLibrary.simpleMessage("粘贴"),
    "pleaseBindWebDAV": MessageLookupByLibrary.simpleMessage("请绑定WebDAV"),
    "pleaseEnterScriptName": MessageLookupByLibrary.simpleMessage("请输入脚本名称"),
    "pleaseInputAdminPassword": MessageLookupByLibrary.simpleMessage(
      "请输入管理员密码",
    ),
    "pleaseUploadValidQrcode": MessageLookupByLibrary.simpleMessage(
      "请上传有效的二维码",
    ),
    "port": MessageLookupByLibrary.simpleMessage("端口"),
    "portConflictTip": MessageLookupByLibrary.simpleMessage("请输入不同的端口"),
    "portTip": m55,
    "preferH3Desc": MessageLookupByLibrary.simpleMessage("优先使用DOH的http/3"),
    "prerequisites": MessageLookupByLibrary.simpleMessage("前置条件"),
    "pressKeyboard": MessageLookupByLibrary.simpleMessage("请按下按键"),
    "preview": MessageLookupByLibrary.simpleMessage("预览"),
    "process": MessageLookupByLibrary.simpleMessage("进程"),
    "profile": MessageLookupByLibrary.simpleMessage("配置"),
    "profileAutoUpdateIntervalInvalidValidationDesc":
        MessageLookupByLibrary.simpleMessage("请输入有效间隔时间格式"),
    "profileAutoUpdateIntervalNullValidationDesc":
        MessageLookupByLibrary.simpleMessage("请输入自动更新间隔时间"),
    "profileHasUpdate": MessageLookupByLibrary.simpleMessage(
      "配置文件已经修改,是否关闭自动更新 ",
    ),
    "profileNameNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "请输入配置名称",
    ),
    "profileUrlInvalidValidationDesc": MessageLookupByLibrary.simpleMessage(
      "请输入有效配置URL",
    ),
    "profileUrlNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "请输入配置URL",
    ),
    "profiles": MessageLookupByLibrary.simpleMessage("配置"),
    "profilesSort": MessageLookupByLibrary.simpleMessage("配置排序"),
    "project": MessageLookupByLibrary.simpleMessage("项目"),
    "providers": MessageLookupByLibrary.simpleMessage("提供者"),
    "proxies": MessageLookupByLibrary.simpleMessage("代理"),
    "proxiesEmpty": MessageLookupByLibrary.simpleMessage("代理为空"),
    "proxyChains": MessageLookupByLibrary.simpleMessage("代理链"),
    "proxyDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "检测到选中的代理存在异常",
    ),
    "proxyFilter": MessageLookupByLibrary.simpleMessage("节点过滤器"),
    "proxyGroup": MessageLookupByLibrary.simpleMessage("策略组"),
    "proxyGroupDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "检测到当前策略组异常",
    ),
    "proxyGroupEmpty": MessageLookupByLibrary.simpleMessage("策略组为空"),
    "proxyGroupNameDuplicate": MessageLookupByLibrary.simpleMessage("策略组名称重复"),
    "proxyGroupNameEmpty": MessageLookupByLibrary.simpleMessage("策略组名称不能为空"),
    "proxyNameserver": MessageLookupByLibrary.simpleMessage("代理域名服务器"),
    "proxyNameserverDesc": MessageLookupByLibrary.simpleMessage("用于解析代理节点的域名"),
    "proxyPort": MessageLookupByLibrary.simpleMessage("代理端口"),
    "proxyProviderDetectedAbnormal": MessageLookupByLibrary.simpleMessage(
      "检测到选中的代理集存在异常",
    ),
    "proxyProviders": MessageLookupByLibrary.simpleMessage("代理集"),
    "proxyProvidersEmpty": MessageLookupByLibrary.simpleMessage("代理集为空"),
    "proxyProvidersNotEmpty": MessageLookupByLibrary.simpleMessage("代理集不能为空"),
    "proxyType": MessageLookupByLibrary.simpleMessage("代理类型"),
    "pruneCache": MessageLookupByLibrary.simpleMessage("修剪缓存"),
    "pureBlackMode": MessageLookupByLibrary.simpleMessage("纯黑模式"),
    "qrcode": MessageLookupByLibrary.simpleMessage("二维码"),
    "qrcodeDesc": MessageLookupByLibrary.simpleMessage("扫描二维码获取配置文件"),
    "quickFill": MessageLookupByLibrary.simpleMessage("一键填入"),
    "rainbowScheme": MessageLookupByLibrary.simpleMessage("彩虹"),
    "redirPort": MessageLookupByLibrary.simpleMessage("Redir端口"),
    "redo": MessageLookupByLibrary.simpleMessage("重做"),
    "remote": MessageLookupByLibrary.simpleMessage("远程"),
    "remoteBackupDesc": MessageLookupByLibrary.simpleMessage("备份数据到WebDAV"),
    "remoteDestination": MessageLookupByLibrary.simpleMessage("远程目标"),
    "remove": MessageLookupByLibrary.simpleMessage("移除"),
    "rename": MessageLookupByLibrary.simpleMessage("重命名"),
    "request": MessageLookupByLibrary.simpleMessage("请求"),
    "requests": MessageLookupByLibrary.simpleMessage("请求"),
    "requestsDesc": MessageLookupByLibrary.simpleMessage("查看最近请求记录"),
    "reset": MessageLookupByLibrary.simpleMessage("重置"),
    "resetPageChangesTip": MessageLookupByLibrary.simpleMessage(
      "当前页面存在更改，确定重置吗？",
    ),
    "resetTip": MessageLookupByLibrary.simpleMessage("确定要重置吗?"),
    "resources": MessageLookupByLibrary.simpleMessage("资源"),
    "resourcesDesc": MessageLookupByLibrary.simpleMessage("外部资源相关信息"),
    "respectRules": MessageLookupByLibrary.simpleMessage("遵守规则"),
    "respectRulesDesc": MessageLookupByLibrary.simpleMessage(
      "DNS连接跟随rules,需配置proxy-server-nameserver",
    ),
    "restart": MessageLookupByLibrary.simpleMessage("重启"),
    "restartCoreTip": MessageLookupByLibrary.simpleMessage("您确定要重启核心吗？"),
    "restore": MessageLookupByLibrary.simpleMessage("恢复"),
    "restoreAllData": MessageLookupByLibrary.simpleMessage("恢复所有数据"),
    "restoreException": MessageLookupByLibrary.simpleMessage("恢复异常"),
    "restoreFromFileDesc": MessageLookupByLibrary.simpleMessage("通过文件恢复数据"),
    "restoreFromWebDAVDesc": MessageLookupByLibrary.simpleMessage(
      "通过WebDAV恢复数据",
    ),
    "restoreOnlyConfig": MessageLookupByLibrary.simpleMessage("仅恢复配置文件"),
    "restoreStrategy": MessageLookupByLibrary.simpleMessage("恢复策略"),
    "restoreStrategy_compatible": MessageLookupByLibrary.simpleMessage("兼容"),
    "restoreStrategy_override": MessageLookupByLibrary.simpleMessage("覆盖"),
    "restoreSuccess": MessageLookupByLibrary.simpleMessage("恢复成功"),
    "retry": MessageLookupByLibrary.simpleMessage("重试"),
    "routeAddress": MessageLookupByLibrary.simpleMessage("路由地址"),
    "routeAddressDesc": MessageLookupByLibrary.simpleMessage("配置监听路由地址"),
    "routeMode": MessageLookupByLibrary.simpleMessage("路由模式"),
    "routeMode_bypassPrivate": MessageLookupByLibrary.simpleMessage("绕过私有路由地址"),
    "routeMode_config": MessageLookupByLibrary.simpleMessage("使用配置"),
    "ru": MessageLookupByLibrary.simpleMessage("俄语"),
    "rule": MessageLookupByLibrary.simpleMessage("规则"),
    "ruleActionAndDesc": MessageLookupByLibrary.simpleMessage("逻辑规则 AND"),
    "ruleActionDomainDesc": MessageLookupByLibrary.simpleMessage("匹配完整域名"),
    "ruleActionDomainKeywordDesc": MessageLookupByLibrary.simpleMessage(
      "匹配域名关键字",
    ),
    "ruleActionDomainRegexDesc": MessageLookupByLibrary.simpleMessage(
      "通配符匹配，仅支持*和?通配符",
    ),
    "ruleActionDomainSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "匹配域名后缀",
    ),
    "ruleActionDscpDesc": MessageLookupByLibrary.simpleMessage(
      "匹配DSCP标记 (仅限 tproxy udp 入站)",
    ),
    "ruleActionDstPortDesc": MessageLookupByLibrary.simpleMessage("匹配请求目标端口范围"),
    "ruleActionGeoipDesc": MessageLookupByLibrary.simpleMessage("匹配 IP 所属国家代码"),
    "ruleActionGeositeDesc": MessageLookupByLibrary.simpleMessage(
      "匹配 Geosite 内的域名",
    ),
    "ruleActionInNameDesc": MessageLookupByLibrary.simpleMessage("匹配入站名称"),
    "ruleActionInPortDesc": MessageLookupByLibrary.simpleMessage("匹配入站端口"),
    "ruleActionInTypeDesc": MessageLookupByLibrary.simpleMessage("匹配入站类型"),
    "ruleActionInUserDesc": MessageLookupByLibrary.simpleMessage(
      "匹配入站用户名，支持使用 / 分隔多个用户名",
    ),
    "ruleActionIpAsnDesc": MessageLookupByLibrary.simpleMessage("匹配 IP 所属 ASN"),
    "ruleActionIpCidr6Desc": MessageLookupByLibrary.simpleMessage(
      "匹配 IP 地址范围, IP-CIDR6 只是一个别名",
    ),
    "ruleActionIpCidrDesc": MessageLookupByLibrary.simpleMessage("匹配 IP 地址范围"),
    "ruleActionIpSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "匹配 IP 后缀范围",
    ),
    "ruleActionMatchDesc": MessageLookupByLibrary.simpleMessage("匹配所有请求，无需条件"),
    "ruleActionNetworkDesc": MessageLookupByLibrary.simpleMessage("匹配TCP或者UDP"),
    "ruleActionNotDesc": MessageLookupByLibrary.simpleMessage("逻辑规则 NOT"),
    "ruleActionOrDesc": MessageLookupByLibrary.simpleMessage("逻辑规则 OR"),
    "ruleActionProcessNameDesc": MessageLookupByLibrary.simpleMessage(
      "使用进程匹配，在Android平台可以匹配包名",
    ),
    "ruleActionProcessNameRegexDesc": MessageLookupByLibrary.simpleMessage(
      "使用进程名称正则表达式匹配，在Android平台可以匹配包名",
    ),
    "ruleActionProcessPathDesc": MessageLookupByLibrary.simpleMessage(
      "使用完整进程路径匹配",
    ),
    "ruleActionProcessPathRegexDesc": MessageLookupByLibrary.simpleMessage(
      "使用进程路径正则表达式匹配",
    ),
    "ruleActionRuleSetDesc": MessageLookupByLibrary.simpleMessage(
      "引用规则集合，需配置rule-providers",
    ),
    "ruleActionSrcGeoipDesc": MessageLookupByLibrary.simpleMessage(
      "匹配来源 IP 所属国家代码",
    ),
    "ruleActionSrcIpAsnDesc": MessageLookupByLibrary.simpleMessage(
      "匹配来源 IP 所属 ASN",
    ),
    "ruleActionSrcIpCidrDesc": MessageLookupByLibrary.simpleMessage(
      "匹配来源 IP 地址范围",
    ),
    "ruleActionSrcIpSuffixDesc": MessageLookupByLibrary.simpleMessage(
      "匹配来源 IP 后缀范围",
    ),
    "ruleActionSrcPortDesc": MessageLookupByLibrary.simpleMessage("匹配请求来源端口范围"),
    "ruleActionSubRuleDesc": MessageLookupByLibrary.simpleMessage(
      "匹配至子规则,需要注意括号的使用",
    ),
    "ruleActionUidDesc": MessageLookupByLibrary.simpleMessage(
      "匹配 Linux USER ID",
    ),
    "ruleEmpty": MessageLookupByLibrary.simpleMessage("规则为空"),
    "ruleName": MessageLookupByLibrary.simpleMessage("规则名称"),
    "ruleProviders": MessageLookupByLibrary.simpleMessage("规则集"),
    "ruleSet": MessageLookupByLibrary.simpleMessage("规则集"),
    "ruleTarget": MessageLookupByLibrary.simpleMessage("规则目标"),
    "rulesAndScripts": MessageLookupByLibrary.simpleMessage("路由与规则"),
    "rulesAndScriptsDesc": MessageLookupByLibrary.simpleMessage("附加规则与脚本"),
    "save": MessageLookupByLibrary.simpleMessage("保存"),
    "saveChanges": MessageLookupByLibrary.simpleMessage("是否保存更改？"),
    "savedNextVpnStart": MessageLookupByLibrary.simpleMessage(
      "已保存：下次连接 VPN 生效",
    ),
    "script": MessageLookupByLibrary.simpleMessage("脚本"),
    "scriptModeDesc": MessageLookupByLibrary.simpleMessage(
      "脚本模式，使用外部扩展脚本，提供一键覆写配置的能力",
    ),
    "search": MessageLookupByLibrary.simpleMessage("搜索"),
    "searchNoResults": MessageLookupByLibrary.simpleMessage("未找到匹配的功能"),
    "searchToolsHint": MessageLookupByLibrary.simpleMessage("搜索功能与设置"),
    "seconds": MessageLookupByLibrary.simpleMessage("秒"),
    "secondsCount": m56,
    "selectAll": MessageLookupByLibrary.simpleMessage("全选"),
    "selectInvert": MessageLookupByLibrary.simpleMessage("反选"),
    "selectProxies": MessageLookupByLibrary.simpleMessage("选择代理"),
    "selectProxyProviders": MessageLookupByLibrary.simpleMessage("选择代理集"),
    "selectRuleSet": MessageLookupByLibrary.simpleMessage("请选择规则集"),
    "selectSplitStrategy": MessageLookupByLibrary.simpleMessage("请选择分流策略"),
    "selectSubRule": MessageLookupByLibrary.simpleMessage("请选择子规则"),
    "selected": MessageLookupByLibrary.simpleMessage("已选择"),
    "selectedCountTitle": m57,
    "settings": MessageLookupByLibrary.simpleMessage("设置"),
    "share": MessageLookupByLibrary.simpleMessage("分享"),
    "shareLogsTitle": MessageLookupByLibrary.simpleMessage("分享日志"),
    "shareSheetNotStarted": MessageLookupByLibrary.simpleMessage("分享面板未拉起"),
    "show": MessageLookupByLibrary.simpleMessage("显示"),
    "shrink": MessageLookupByLibrary.simpleMessage("紧凑"),
    "silentLaunch": MessageLookupByLibrary.simpleMessage("静默启动"),
    "silentLaunchDesc": MessageLookupByLibrary.simpleMessage("后台启动"),
    "size": MessageLookupByLibrary.simpleMessage("尺寸"),
    "socksPort": MessageLookupByLibrary.simpleMessage("Socks端口"),
    "sort": MessageLookupByLibrary.simpleMessage("排序"),
    "sortAndSource": MessageLookupByLibrary.simpleMessage("排序与来源"),
    "source": MessageLookupByLibrary.simpleMessage("来源"),
    "sourceIp": MessageLookupByLibrary.simpleMessage("源IP"),
    "specialProxy": MessageLookupByLibrary.simpleMessage("特殊代理"),
    "specialRules": MessageLookupByLibrary.simpleMessage("特殊规则"),
    "speedStatistics": MessageLookupByLibrary.simpleMessage("网速统计"),
    "splitStrategy": MessageLookupByLibrary.simpleMessage("分流策略"),
    "splitStrategyNotEmpty": MessageLookupByLibrary.simpleMessage("分流策略不能为空"),
    "ssidsEmpty": MessageLookupByLibrary.simpleMessage("SSIDs为空"),
    "stackMode": MessageLookupByLibrary.simpleMessage("栈模式"),
    "standard": MessageLookupByLibrary.simpleMessage("标准"),
    "standardModeDesc": MessageLookupByLibrary.simpleMessage(
      "标准模式，覆写基本配置，提供简单追加规则能力",
    ),
    "start": MessageLookupByLibrary.simpleMessage("启动"),
    "startVpn": MessageLookupByLibrary.simpleMessage("正在启动VPN..."),
    "startupRestore": MessageLookupByLibrary.simpleMessage("启动时恢复上次状态"),
    "startupRestoreDesc": MessageLookupByLibrary.simpleMessage(
      "打开 App 时，如果上次 VPN 是开着的就自动开启。开机自动开启由系统「始终开启的 VPN」控制。",
    ),
    "status": MessageLookupByLibrary.simpleMessage("状态"),
    "statusDesc": MessageLookupByLibrary.simpleMessage("关闭后将使用系统DNS"),
    "statusSaved": MessageLookupByLibrary.simpleMessage("已保存"),
    "statusUnsaved": MessageLookupByLibrary.simpleMessage("未保存"),
    "stop": MessageLookupByLibrary.simpleMessage("暂停"),
    "stopVpn": MessageLookupByLibrary.simpleMessage("正在停止VPN..."),
    "style": MessageLookupByLibrary.simpleMessage("风格"),
    "subRule": MessageLookupByLibrary.simpleMessage("子规则"),
    "subRuleEmpty": MessageLookupByLibrary.simpleMessage("子规则为空"),
    "subRuleNotEmpty": MessageLookupByLibrary.simpleMessage("子规则不能为空"),
    "submit": MessageLookupByLibrary.simpleMessage("提交"),
    "suspended": MessageLookupByLibrary.simpleMessage("挂起中..."),
    "sync": MessageLookupByLibrary.simpleMessage("同步"),
    "system": MessageLookupByLibrary.simpleMessage("系统"),
    "systemApp": MessageLookupByLibrary.simpleMessage("系统应用"),
    "systemProxy": MessageLookupByLibrary.simpleMessage("系统代理"),
    "systemProxyDesc": MessageLookupByLibrary.simpleMessage("设置系统代理"),
    "tab": MessageLookupByLibrary.simpleMessage("标签页"),
    "tabAnimation": MessageLookupByLibrary.simpleMessage("选项卡动画"),
    "tabAnimationDesc": MessageLookupByLibrary.simpleMessage("仅在移动视图中有效"),
    "tapToAuthorize": MessageLookupByLibrary.simpleMessage("点击授权"),
    "tcpConcurrent": MessageLookupByLibrary.simpleMessage("TCP并发"),
    "tcpConcurrentDesc": MessageLookupByLibrary.simpleMessage("开启后允许TCP并发"),
    "testInterval": MessageLookupByLibrary.simpleMessage("测试间隔"),
    "testUrl": MessageLookupByLibrary.simpleMessage("测速链接"),
    "testWhenUsed": MessageLookupByLibrary.simpleMessage("使用时测试"),
    "textScale": MessageLookupByLibrary.simpleMessage("文本缩放"),
    "theme": MessageLookupByLibrary.simpleMessage("主题"),
    "themeColor": MessageLookupByLibrary.simpleMessage("主题色彩"),
    "themeDesc": MessageLookupByLibrary.simpleMessage("设置深色模式，调整色彩"),
    "themeMode": MessageLookupByLibrary.simpleMessage("主题模式"),
    "tight": MessageLookupByLibrary.simpleMessage("紧凑"),
    "time": MessageLookupByLibrary.simpleMessage("时间"),
    "timeout": MessageLookupByLibrary.simpleMessage("超时"),
    "tip": MessageLookupByLibrary.simpleMessage("提示"),
    "toggle": MessageLookupByLibrary.simpleMessage("切换"),
    "tonalSpotScheme": MessageLookupByLibrary.simpleMessage("调性点缀"),
    "tools": MessageLookupByLibrary.simpleMessage("工具"),
    "toolsGroupAppearance": MessageLookupByLibrary.simpleMessage("界面与外观"),
    "toolsGroupDataBackup": MessageLookupByLibrary.simpleMessage("数据与备份"),
    "toolsGroupDiagnostics": MessageLookupByLibrary.simpleMessage("记录与诊断"),
    "toolsGroupNetwork": MessageLookupByLibrary.simpleMessage("网络与连接"),
    "tproxyPort": MessageLookupByLibrary.simpleMessage("Tproxy端口"),
    "trafficUsage": MessageLookupByLibrary.simpleMessage("流量统计"),
    "tun": MessageLookupByLibrary.simpleMessage("虚拟网卡"),
    "tunDesc": MessageLookupByLibrary.simpleMessage("仅在管理员模式生效"),
    "turnOff": MessageLookupByLibrary.simpleMessage("关闭"),
    "turnOn": MessageLookupByLibrary.simpleMessage("开启"),
    "uiLayout": MessageLookupByLibrary.simpleMessage("UI 布局"),
    "uiLayoutApplied": m58,
    "uiLayoutApplyFailed": m59,
    "uiLayoutBuiltinDefault": MessageLookupByLibrary.simpleMessage("内置默认布局"),
    "uiLayoutClipboardEmpty": MessageLookupByLibrary.simpleMessage("剪贴板是空的"),
    "uiLayoutCopied": m60,
    "uiLayoutCopyJson": MessageLookupByLibrary.simpleMessage("复制 JSON"),
    "uiLayoutCurrent": MessageLookupByLibrary.simpleMessage("当前"),
    "uiLayoutCurrentName": m61,
    "uiLayoutCustomPreset": MessageLookupByLibrary.simpleMessage(
      "自定义预设（点下方任意一项切换）",
    ),
    "uiLayoutDefaultPresetName": m62,
    "uiLayoutDeleteBody": MessageLookupByLibrary.simpleMessage(
      "只删预设文件，不影响其它设置。",
    ),
    "uiLayoutDeleteFailed": m63,
    "uiLayoutDeleteTitle": m64,
    "uiLayoutDeleted": m65,
    "uiLayoutDownload": MessageLookupByLibrary.simpleMessage("下载"),
    "uiLayoutDownloadFailed": m66,
    "uiLayoutEntryDesc": MessageLookupByLibrary.simpleMessage(
      "导入 ui.json 换布局，不需要重新装包",
    ),
    "uiLayoutFromClipboard": MessageLookupByLibrary.simpleMessage("从剪贴板"),
    "uiLayoutFromClipboardDesc": MessageLookupByLibrary.simpleMessage(
      "把 JSON 粘贴进来",
    ),
    "uiLayoutFromFile": MessageLookupByLibrary.simpleMessage("从文件"),
    "uiLayoutFromFileDesc": MessageLookupByLibrary.simpleMessage("选一个 .json"),
    "uiLayoutFromUrl": MessageLookupByLibrary.simpleMessage("从 URL"),
    "uiLayoutImportFailed": m67,
    "uiLayoutImportNew": MessageLookupByLibrary.simpleMessage("导入为新预设"),
    "uiLayoutImportUrlTitle": MessageLookupByLibrary.simpleMessage("从 URL 导入"),
    "uiLayoutImported": m68,
    "uiLayoutLoadFailed": MessageLookupByLibrary.simpleMessage(
      "上次读取失败，已回落默认布局",
    ),
    "uiLayoutLoading": MessageLookupByLibrary.simpleMessage("加载中…"),
    "uiLayoutOther": MessageLookupByLibrary.simpleMessage("其它"),
    "uiLayoutPresetBuiltin": MessageLookupByLibrary.simpleMessage("内置"),
    "uiLayoutPresetImported": MessageLookupByLibrary.simpleMessage("导入"),
    "uiLayoutPresetInUse": MessageLookupByLibrary.simpleMessage("使用中"),
    "uiLayoutPresetList": MessageLookupByLibrary.simpleMessage("布局列表"),
    "uiLayoutPresetName": MessageLookupByLibrary.simpleMessage("预设名称"),
    "uiLayoutPresetNameHint": MessageLookupByLibrary.simpleMessage("例如：极简风格"),
    "uiLayoutPresetUndeletable": MessageLookupByLibrary.simpleMessage("不可删除"),
    "uiLayoutReadFailed": m69,
    "uiLayoutRestoreDefault": MessageLookupByLibrary.simpleMessage("恢复默认"),
    "uiLayoutRestoreDefaultDesc": MessageLookupByLibrary.simpleMessage(
      "应用「默认风格」",
    ),
    "uiLayoutSaveAndApply": MessageLookupByLibrary.simpleMessage("保存并应用"),
    "uiLayoutSkipped": m70,
    "uiLayoutUrlEmpty": MessageLookupByLibrary.simpleMessage("URL 返回空内容"),
    "undo": MessageLookupByLibrary.simpleMessage("撤销"),
    "unifiedDelay": MessageLookupByLibrary.simpleMessage("统一延迟"),
    "unifiedDelayDesc": MessageLookupByLibrary.simpleMessage("去除握手等额外延迟"),
    "unknown": MessageLookupByLibrary.simpleMessage("未知"),
    "unknownNetworkError": MessageLookupByLibrary.simpleMessage("未知网络错误"),
    "unnamed": MessageLookupByLibrary.simpleMessage("未命名"),
    "update": MessageLookupByLibrary.simpleMessage("更新"),
    "upload": MessageLookupByLibrary.simpleMessage("上传"),
    "uploadFailed": MessageLookupByLibrary.simpleMessage("上传失败"),
    "uploadLogs": MessageLookupByLibrary.simpleMessage("上传日志"),
    "uploadSuccess": MessageLookupByLibrary.simpleMessage("日志已上传"),
    "uploadingLogs": MessageLookupByLibrary.simpleMessage("正在上传日志…"),
    "url": MessageLookupByLibrary.simpleMessage("URL"),
    "urlDesc": MessageLookupByLibrary.simpleMessage("通过URL获取配置文件"),
    "urlTip": m71,
    "useHosts": MessageLookupByLibrary.simpleMessage("使用Hosts"),
    "useSystemHosts": MessageLookupByLibrary.simpleMessage("使用系统Hosts"),
    "userAgent": MessageLookupByLibrary.simpleMessage("用户代理"),
    "value": MessageLookupByLibrary.simpleMessage("值"),
    "versionAndInfo": MessageLookupByLibrary.simpleMessage("版本与信息"),
    "versionAndInfoDesc": MessageLookupByLibrary.simpleMessage("版本、检查更新与开源信息"),
    "vibrantScheme": MessageLookupByLibrary.simpleMessage("活力"),
    "view": MessageLookupByLibrary.simpleMessage("查看"),
    "vpnConfigChangeDetected": MessageLookupByLibrary.simpleMessage(
      "检测到VPN相关配置改动",
    ),
    "vpnEnableDesc": MessageLookupByLibrary.simpleMessage(
      "通过VpnService自动路由系统所有流量",
    ),
    "vpnTip": MessageLookupByLibrary.simpleMessage("重启VPN后改变生效"),
    "webDAVConfiguration": MessageLookupByLibrary.simpleMessage("WebDAV配置"),
    "whitelistMode": MessageLookupByLibrary.simpleMessage("白名单模式"),
    "yearsAgo": m72,
    "zeroTier": MessageLookupByLibrary.simpleMessage("ZeroTier"),
    "zeroTierDisabled": MessageLookupByLibrary.simpleMessage("未启用"),
    "zeroTierEnableLabel": MessageLookupByLibrary.simpleMessage("组网启用"),
    "zeroTierEntryDesc": MessageLookupByLibrary.simpleMessage(
      "ZeroTier Network ID / 内网互联设置",
    ),
    "zeroTierGroup": MessageLookupByLibrary.simpleMessage("ZeroTier 组网"),
    "zeroTierGuideTitle": MessageLookupByLibrary.simpleMessage("首次配置指引"),
    "zeroTierIntro": MessageLookupByLibrary.simpleMessage(
      "ZeroTier 网络互联：配置 Network ID 后，命中 ZeroTier Managed Routes 的流量走 ZeroTier 内网，其余流量走 mihomo。",
    ),
    "zeroTierLog": MessageLookupByLibrary.simpleMessage("ZeroTier 日志"),
    "zeroTierLogDesc": MessageLookupByLibrary.simpleMessage(
      "诊断文件始终记录（约 1–2 MB/天），开关只控制界面列表",
    ),
    "zeroTierNetworkIdHint": MessageLookupByLibrary.simpleMessage(
      "16 位十六进制 Network ID（留空 = 未配置）",
    ),
    "zeroTierNetworkSummary": m73,
    "zeroTierNodeSummary": m74,
    "zeroTierNotConfigured": MessageLookupByLibrary.simpleMessage(
      "ZeroTier 未配置",
    ),
    "zeroTierOk": MessageLookupByLibrary.simpleMessage("正常"),
    "zeroTierRoutesCount": m75,
    "zeroTierRunning": MessageLookupByLibrary.simpleMessage("运行中"),
    "zeroTierStarting": MessageLookupByLibrary.simpleMessage("启动中"),
    "zeroTierStartingDetail": MessageLookupByLibrary.simpleMessage("引擎启动中"),
    "zeroTierStatusDisabled": m76,
    "zeroTierStatusInvalid": m77,
    "zeroTierStatusSaveFailed": MessageLookupByLibrary.simpleMessage(
      "保存失败（core 未接受），请检查 ID",
    ),
    "zeroTierStatusSaved": m78,
    "zeroTierStatusUnconfigured": MessageLookupByLibrary.simpleMessage(
      "未配置：仅使用 mihomo（不组网）",
    ),
    "zeroTierStatusWaitingVpn": m79,
    "zeroTierStep1": MessageLookupByLibrary.simpleMessage(
      "1. 先在「配置文件」页导入 Clash 配置（订阅链接/文件），此时首页才会出现启动 VPN 的按钮。",
    ),
    "zeroTierStep2": MessageLookupByLibrary.simpleMessage(
      "2. 在本页填写 ZeroTier Network ID（可在 ZeroTier Central 创建网络后获得）。",
    ),
    "zeroTierStep3": MessageLookupByLibrary.simpleMessage(
      "3. 启动 VPN（首次会弹出系统授权），然后在 ZeroTier Central 授权本机节点。",
    ),
    "zeroTierStep4": MessageLookupByLibrary.simpleMessage(
      "4. 修改 Network ID 或在网络页启用/停用组网，都要重启 VPN 后生效；停用组网不会清空 ID。",
    ),
    "zeroTierSteps": MessageLookupByLibrary.simpleMessage("使用步骤"),
    "zeroTierStopped": MessageLookupByLibrary.simpleMessage("已停止"),
    "zeroTierStoppedDetail": MessageLookupByLibrary.simpleMessage("引擎已停止"),
    "zeroTierStopping": MessageLookupByLibrary.simpleMessage("停止中"),
    "zeroTierStoppingDetail": MessageLookupByLibrary.simpleMessage("引擎停止中"),
    "zeroTierUnconfigured": MessageLookupByLibrary.simpleMessage("未配置"),
    "zeroTierViewLogs": MessageLookupByLibrary.simpleMessage("查看 ZeroTier 日志"),
    "zeroTierViewRealtime": MessageLookupByLibrary.simpleMessage("查看实时状态"),
    "zeroTierWaitingIp": MessageLookupByLibrary.simpleMessage("引擎运行中，等待分配 IP"),
    "zh_CN": MessageLookupByLibrary.simpleMessage("中文简体"),
  };
}
