import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/views/application_setting.dart';
import 'package:fl_clash/views/zerotier.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';

import 'crash_diagnostics_page.dart';
import 'dns_page.dart';
import 'log_settings_page.dart';
import 'network_config.dart';
import 'tools_registry.dart';

class ToolSearchResult {
  final String id;
  final String title;
  final String description;
  final List<String> keywords;
  final String path;
  final String groupId;
  final WidgetBuilder pageBuilder;
  final String? highlightText;
  final FeatureEffectTiming? timing;

  const ToolSearchResult({
    required this.id,
    required this.title,
    this.description = '',
    this.keywords = const [],
    required this.path,
    required this.groupId,
    required this.pageBuilder,
    this.highlightText,
    this.timing,
  });

  int score(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return 0;
    }
    final title = this.title.toLowerCase();
    var score = 0;
    if (title == q) {
      score += 100;
    } else if (title.startsWith(q)) {
      score += 80;
    } else if (title.contains(q)) {
      score += 60;
    }
    for (final keyword in keywords) {
      final k = keyword.toLowerCase();
      if (k == q) {
        score += 50;
      } else if (k.contains(q) || (k.length >= 2 && q.contains(k))) {
        score += 30;
      }
    }
    if (description.toLowerCase().contains(q)) {
      score += 15;
    }
    if (path.toLowerCase().contains(q)) {
      score += 10;
    }
    return score;
  }
}

List<ToolSearchResult> searchToolFeatures({
  required BuildContext context,
  required List<ToolsGroupSpec> groups,
  required String query,
}) {
  final q = query.trim();
  if (q.isEmpty) {
    return const [];
  }
  final index = buildToolSearchResults(context: context, groups: groups);
  final scored = <(ToolSearchResult, int)>[];
  for (final item in index) {
    final score = item.score(q);
    if (score > 0) {
      scored.add((item, score));
    }
  }
  scored.sort((a, b) {
    final byScore = b.$2.compareTo(a.$2);
    if (byScore != 0) {
      return byScore;
    }
    return a.$1.title.compareTo(b.$1.title);
  });
  return [for (final item in scored) item.$1];
}

List<ToolSearchResult> buildToolSearchResults({
  required BuildContext context,
  required List<ToolsGroupSpec> groups,
}) {
  final results = <ToolSearchResult>[];
  for (final group in groups) {
    for (final entry in group.entries) {
      final path = group.title == null
          ? entry.title
          : '${group.title} › ${entry.title}';
      final builder = entry.pageBuilder;
      results.add(
        ToolSearchResult(
          id: entry.id,
          title: entry.title,
          description: entry.description,
          keywords: entry.keywords,
          path: path,
          groupId: group.id,
          timing: effectTimingFor(entry.id),
          pageBuilder: builder ??
              (ctx) => _EntryHostPage(
                title: entry.title,
                child: Builder(builder: entry.builder),
              ),
        ),
      );
    }
  }
  results.addAll(_buildSettingEntries(context));
  return results;
}

class _EntryHostPage extends StatelessWidget {
  final String title;
  final Widget child;

  const _EntryHostPage({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: title,
      body: ListView(
        padding: const EdgeInsets.only(top: 8),
        children: [child],
      ),
    );
  }
}

List<ToolSearchResult> _buildSettingEntries(BuildContext context) {
  final l = context.appLocalizations;
  final entries = <ToolSearchResult>[];
  void add({
    required String id,
    required String title,
    required String groupId,
    required String path,
    required String description,
    required List<String> keywords,
    required WidgetBuilder pageBuilder,
    String? highlightText,
  }) {
    entries.add(
      ToolSearchResult(
        id: id,
        title: title,
        description: description,
        keywords: keywords,
        path: path,
        groupId: groupId,
        pageBuilder: pageBuilder,
        highlightText: highlightText ?? title,
        timing: effectTimingFor(id),
      ),
    );
  }

  String joinPath(List<String> parts) =>
      parts.where((part) => part.trim().isNotEmpty).join(' › ');

  String networkPath(String section) => joinPath([
        l.toolsGroupNetwork,
        l.networkConfig,
        section,
      ]);
  String dnsPath(String section) => joinPath([
        l.toolsGroupNetwork,
        l.dnsTitle,
        section,
      ]);
  final logsPath = joinPath([
    l.toolsGroupDiagnostics,
    l.logsCenter,
    l.logSettings,
  ]);
  String appPath(String section) => joinPath([l.appBehavior, section]);
  final crashPath = joinPath([
    l.toolsGroupDiagnostics,
    l.crashDiagnostics,
  ]);

  WidgetBuilder networkPage() {
    return (_) => const NetworkConfigPage();
  }

  WidgetBuilder dnsPage() {
    return (_) => const DnsPage();
  }

  WidgetBuilder logsPage() {
    return (_) => const LogSettingsPage();
  }

  WidgetBuilder appPage() {
    return (_) => const ApplicationSettingView();
  }

  WidgetBuilder crashPage() {
    return (_) => const CrashDiagnosticsPage();
  }

  add(
    id: 'network.vpn',
    title: 'VPN',
    groupId: 'network',
    path: networkPath(l.networkSectionProxy),
    description: l.vpnEnableDesc,
    keywords: const ['vpn', 'tun', 'proxy', '代理', '虚拟网卡'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.allow_bypass',
    title: l.allowBypass,
    groupId: 'network',
    path: networkPath(l.networkSectionProxy),
    description: l.allowBypassDesc,
    keywords: const ['bypass', 'bypass vpn', '绕过', '不走vpn'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.dns_hijacking',
    title: l.dnsHijacking,
    groupId: 'network',
    path: networkPath(l.networkSectionProxy),
    description: '',
    keywords: const ['dns', 'hijack', 'hijacking', '劫持'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.stack',
    title: l.stackMode,
    groupId: 'network',
    path: networkPath(l.networkSectionRouteStack),
    description: '',
    keywords: const ['stack', 'tun', 'stack mode', '栈', '栈模式'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.route_mode',
    title: l.routeMode,
    groupId: 'network',
    path: networkPath(l.networkSectionRouteStack),
    description: '',
    keywords: const ['route', 'route mode', '路由', '路由模式'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.route_address',
    title: l.routeAddress,
    groupId: 'network',
    path: networkPath(l.networkSectionRouteStack),
    description: l.routeAddressDesc,
    keywords: const ['route', 'address', '路由地址', '监听地址'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.allow_lan',
    title: l.allowLan,
    groupId: 'network',
    path: networkPath(l.networkSectionLocalPorts),
    description: l.allowLanDesc,
    keywords: const ['lan', 'local', '局域网', '局域网访问'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.port',
    title: l.port,
    groupId: 'network',
    path: networkPath(l.networkSectionLocalPorts),
    description: '',
    keywords: const ['port', 'mixed port', '端口', '混合端口'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.unified_delay',
    title: l.unifiedDelay,
    groupId: 'network',
    path: networkPath(l.networkSectionConnection),
    description: l.unifiedDelayDesc,
    keywords: const ['delay', 'latency', '测速', '延迟'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.tcp_concurrent',
    title: l.tcpConcurrent,
    groupId: 'network',
    path: networkPath(l.networkSectionConnection),
    description: l.tcpConcurrentDesc,
    keywords: const ['tcp', 'concurrent', '并发'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.test_url',
    title: l.testUrl,
    groupId: 'network',
    path: networkPath(l.networkSectionConnection),
    description: '',
    keywords: const ['test url', 'url', '测速链接', '测速'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.user_agent',
    title: l.userAgent,
    groupId: 'network',
    path: networkPath(l.networkSectionIdentity),
    description: '',
    keywords: const ['ua', 'user agent', 'user-agent', '代理标识'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.external_controller',
    title: l.externalController,
    groupId: 'network',
    path: networkPath(l.networkSectionControl),
    description: l.externalControllerDesc,
    keywords: const ['controller', 'api', '控制接口', '外部控制'],
    pageBuilder: networkPage(),
  );
  add(
    id: 'network.geodata_loader',
    title: l.geodataLoader,
    groupId: 'network',
    path: networkPath(l.networkSectionData),
    description: l.geodataLoaderDesc,
    keywords: const ['geo', 'geodata', 'resource', '资源', '低内存'],
    pageBuilder: networkPage(),
  );

  add(
    id: 'dns.override',
    title: l.overrideDns,
    groupId: 'network',
    path: dnsPath(l.dnsSectionSwitch),
    description: l.overrideDnsDesc,
    keywords: const ['override dns', 'dns override', '覆写dns', '覆盖dns'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.guard',
    title: l.dnsGuard,
    groupId: 'network',
    path: dnsPath(l.dnsSectionSwitch),
    description: l.dnsGuardDesc,
    keywords: const ['dns guard', 'dns守护', '分流', 'dns 分流'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.mode',
    title: l.dnsMode,
    groupId: 'network',
    path: dnsPath(l.dnsSectionMode),
    description: '',
    keywords: const ['dns mode', 'fakeip', 'redir host', 'dns模式'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.default_nameserver',
    title: l.defaultNameserver,
    groupId: 'network',
    path: dnsPath(l.dnsSectionServers),
    description: l.defaultNameserverDesc,
    keywords: const ['default nameserver', 'dns server', '默认dns', '默认域名服务器'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.nameserver_policy',
    title: l.nameserverPolicy,
    groupId: 'network',
    path: dnsPath(l.dnsSectionServers),
    description: l.nameserverPolicyDesc,
    keywords: const ['nameserver policy', 'dns policy', 'dns策略', '域名服务器策略'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.nameserver',
    title: l.nameserver,
    groupId: 'network',
    path: dnsPath(l.dnsSectionServers),
    description: l.nameserverDesc,
    keywords: const ['nameserver', 'dns server', '域名服务器', 'dns服务器'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.fallback',
    title: l.fallback,
    groupId: 'network',
    path: dnsPath(l.dnsSectionServers),
    description: l.fallbackDesc,
    keywords: const ['fallback', 'fallback dns', '备用dns', '兜底dns'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.proxy_nameserver',
    title: l.proxyNameserver,
    groupId: 'network',
    path: dnsPath(l.dnsSectionServers),
    description: l.proxyNameserverDesc,
    keywords: const ['proxy nameserver', '代理域名服务器', '节点解析'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.hosts',
    title: 'Hosts',
    groupId: 'network',
    path: dnsPath(l.dnsSectionHosts),
    description: l.hostsDesc,
    keywords: const ['hosts', 'host', 'hosts映射', '域名映射'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.use_hosts',
    title: l.useHosts,
    groupId: 'network',
    path: dnsPath(l.dnsSectionHosts),
    description: '',
    keywords: const ['use hosts', '启用hosts', 'hosts开关'],
    pageBuilder: dnsPage(),
  );
  add(
    id: 'dns.append_system_dns',
    title: l.appendSystemDns,
    groupId: 'network',
    path: dnsPath(l.dnsSectionHosts),
    description: l.appendSystemDnsTip,
    keywords: const ['append system dns', '系统dns', '追加系统dns'],
    pageBuilder: dnsPage(),
  );

  add(
    id: 'zerotier.network_id',
    title: 'ZeroTier Network ID',
    groupId: 'network',
    path: joinPath([l.toolsGroupNetwork, l.zeroTierGroup]),
    description: l.zeroTierEntryDesc,
    keywords: const ['zerotier', 'zt', 'network id', 'nwid', '组网', '网络id'],
    pageBuilder: (_) => const ZeroTierView(),
  );

  add(
    id: 'logs.capture',
    title: l.logcat,
    groupId: 'diagnostics',
    path: logsPath,
    description: l.logcatDesc,
    keywords: const ['log', 'logcat', 'capture', '日志', '日志捕获'],
    pageBuilder: logsPage(),
  );
  add(
    id: 'logs.level',
    title: l.logLevel,
    groupId: 'diagnostics',
    path: logsPath,
    description: '',
    keywords: const ['log level', 'logLevel', '日志等级', '日志级别'],
    pageBuilder: logsPage(),
  );
  if (system.isAndroid) {
    add(
      id: 'logs.verbosity',
      title: l.logVerbosity,
      groupId: 'diagnostics',
      path: logsPath,
      description: l.logVerbosityDesc,
      keywords: const ['verbose', 'log verbosity', '详细日志', '详细程度'],
      pageBuilder: logsPage(),
    );
  }
  add(
    id: 'logs.zerotier_visible',
    title: l.zeroTierLog,
    groupId: 'diagnostics',
    path: logsPath,
    description: l.zeroTierLogDesc,
    keywords: const ['zerotier log', 'zt log', '组网日志', 'zerotier日志'],
    pageBuilder: logsPage(),
  );
  if (system.isAndroid) {
    add(
      id: 'logs.capacity',
      title: l.logCapacity,
      groupId: 'diagnostics',
      path: logsPath,
      description: '',
      keywords: const ['log storage', 'log capacity', '日志容量', '日志存储'],
      pageBuilder: logsPage(),
    );
    add(
      id: 'logs.auto_upload',
      title: l.logAutoUpload,
      groupId: 'diagnostics',
      path: logsPath,
      description: l.logAutoUploadDesc,
      keywords: const ['auto upload', 'upload', '自动上传', 'webdav'],
      pageBuilder: logsPage(),
    );
  }

  add(
    id: 'app.minimize_on_exit',
    title: l.minimizeOnExit,
    groupId: 'app_behavior',
    path: appPath(l.appBehaviorStartExit),
    description: l.minimizeOnExitDesc,
    keywords: const ['minimize', 'exit', '退出', '最小化'],
    pageBuilder: appPage(),
  );
  add(
    id: 'app.startup_restore',
    title: l.startupRestore,
    groupId: 'app_behavior',
    path: appPath(l.appBehaviorStartExit),
    description: l.startupRestoreDesc,
    keywords: const ['restore', 'startup', '启动恢复', '自启'],
    pageBuilder: appPage(),
  );
  if (system.isAndroid) {
    add(
      id: 'app.hide_recent',
      title: l.exclude,
      groupId: 'app_behavior',
      path: appPath(l.appBehaviorStartExit),
      description: l.excludeDesc,
      keywords: const ['recent', 'hidden', '隐藏', '最近任务'],
      pageBuilder: appPage(),
    );
  }
  add(
    id: 'app.tab_animation',
    title: l.tabAnimation,
    groupId: 'app_behavior',
    path: appPath(l.appBehaviorInterface),
    description: l.tabAnimationDesc,
    keywords: const ['animation', 'tab', '动画', '选项卡'],
    pageBuilder: appPage(),
  );
  add(
    id: 'app.close_connections',
    title: l.autoCloseConnections,
    groupId: 'app_behavior',
    path: appPath(l.appBehaviorConnection),
    description: l.autoCloseConnectionsDesc,
    keywords: const ['close connections', 'connections', '关闭连接', '切换节点'],
    pageBuilder: appPage(),
  );
  add(
    id: 'app.only_statistics_proxy',
    title: l.onlyStatisticsProxy,
    groupId: 'app_behavior',
    path: appPath(l.appBehaviorConnection),
    description: l.onlyStatisticsProxyDesc,
    keywords: const ['statistics', 'proxy', '统计', '仅统计'],
    pageBuilder: appPage(),
  );
  add(
    id: 'app.auto_check_update',
    title: l.autoCheckUpdate,
    groupId: 'app_behavior',
    path: appPath(l.appBehaviorMaintenance),
    description: l.autoCheckUpdateDesc,
    keywords: const ['update', 'check update', '检查更新', '更新'],
    pageBuilder: appPage(),
  );

  if (system.isAndroid) {
    add(
      id: 'app.crashlytics',
      title: l.crashlytics,
      groupId: 'diagnostics',
      path: crashPath,
      description: l.crashlyticsTip,
      keywords: const ['crash', 'crash analysis', '崩溃', '崩溃分析'],
      pageBuilder: crashPage(),
    );
    add(
      id: 'export_crash_log',
      title: l.exportCrashLog,
      groupId: 'diagnostics',
      path: crashPath,
      description: l.exportCrashLogDesc,
      keywords: const ['crash log', 'export', '崩溃日志', '导出崩溃日志'],
      pageBuilder: crashPage(),
    );
  }

  return entries;
}

class FeatureHighlightHost extends StatefulWidget {
  final String highlightText;
  final Widget child;

  const FeatureHighlightHost({
    super.key,
    required this.highlightText,
    required this.child,
  });

  @override
  State<FeatureHighlightHost> createState() => _FeatureHighlightHostState();
}

class _FeatureHighlightHostState extends State<FeatureHighlightHost> {
  OverlayEntry? _entry;
  Timer? _removeTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate(0));
  }

  @override
  void dispose() {
    _removeTimer?.cancel();
    _entry?.remove();
    _entry = null;
    super.dispose();
  }

  Future<void> _locate(int attempt) async {
    if (!mounted) {
      return;
    }
    final target = _findTextElement(context as Element, widget.highlightText);
    if (target == null) {
      if (attempt < 15) {
        await Future.delayed(const Duration(milliseconds: 80));
        if (mounted) {
          unawaited(_locate(attempt + 1));
        }
      }
      return;
    }
    await Scrollable.ensureVisible(
      target,
      alignment: 0.35,
      duration: const Duration(milliseconds: 250),
    );
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) {
      return;
    }
    final renderObject = target.renderObject;
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      return;
    }
    final topLeft = renderObject.localToGlobal(Offset.zero);
    final size = renderObject.size;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }
    final top = topLeft.dy - 16;
    final height = size.height + 32;
    final entry = OverlayEntry(
      builder: (overlayContext) {
        final scheme = Theme.of(overlayContext).colorScheme;
        return Positioned(
          left: 8,
          right: 8,
          top: top < 0 ? 0 : top,
          height: height,
          child: IgnorePointer(
            child: Container(
              key: const Key('feature-highlight-overlay'),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.14),
                border: Border.all(color: scheme.primary, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(entry);
    _entry = entry;
    _removeTimer = Timer(const Duration(milliseconds: 2200), () {
      entry.remove();
      if (_entry == entry) {
        _entry = null;
      }
    });
  }

  Element? _findTextElement(Element root, String target) {
    Element? fallback;
    Element? inList;
    void visit(Element element) {
      final w = element.widget;
      if (w is Text && w.data == target) {
        fallback ??= element;
        var hasListTile = false;
        element.visitAncestorElements((ancestor) {
          final ancestorWidget = ancestor.widget;
          if (ancestorWidget is ListTile ||
              ancestorWidget.runtimeType.toString().contains('ListItem')) {
            hasListTile = true;
            return false;
          }
          return true;
        });
        if (hasListTile) {
          inList ??= element;
        }
      }
      element.visitChildren(visit);
    }

    visit(root);
    return inList ?? fallback;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
