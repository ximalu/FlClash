import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../about.dart';
import '../access.dart';
import '../application_setting.dart';
import '../backup_and_restore.dart';
import '../config/on_demand.dart';
import '../connection/connections.dart';
import '../connection/requests.dart';
import '../developer.dart';
import '../logs.dart';
import '../theme.dart';
import '../ui_layout.dart';
import '../zerotier.dart';
import 'crash_diagnostics_page.dart';
import 'dns_page.dart';
import 'network_config.dart';
import 'rules_scripts_page.dart';

class ToolsEntrySpec {
  final String id;
  final String title;
  final String description;
  final List<String> keywords;
  final WidgetBuilder builder;
  final WidgetBuilder? pageBuilder;

  const ToolsEntrySpec({
    required this.id,
    required this.title,
    this.description = '',
    this.keywords = const [],
    required this.builder,
    this.pageBuilder,
  });

  bool matches(String query) {
    if (query.isEmpty) {
      return true;
    }
    final normalized = query.toLowerCase();
    return title.toLowerCase().contains(normalized) ||
        keywords.any((keyword) => keyword.toLowerCase().contains(normalized));
  }
}

class ToolsGroupSpec {
  final String id;
  final String? title;
  final List<ToolsEntrySpec> entries;

  const ToolsGroupSpec({required this.id, this.title, required this.entries});
}

List<ToolsGroupSpec> buildToolsGroups({
  required BuildContext context,
  required bool isMobileView,
  required bool enableDeveloperMode,
}) {
  final appLocalizations = context.appLocalizations;
  return [
    ToolsGroupSpec(
      id: 'network',
      title: appLocalizations.toolsGroupNetwork,
      entries: [
        ToolsEntrySpec(
          id: 'network_config',
          title: appLocalizations.networkConfig,
          description: appLocalizations.networkConfigDesc,
          keywords: const [
            'network',
            'vpn',
            'tun',
            'route',
            'port',
            'ua',
            '网络',
            '路由',
            '端口',
          ],
          builder: (context) => ListItem.open(
            leading: const Icon(Icons.vpn_key),
            title: Text(appLocalizations.networkConfig),
            subtitle: Text(appLocalizations.networkConfigDesc),
            widget: const NetworkConfigPage(),
          ),
          pageBuilder: (_) => const NetworkConfigPage(),
        ),
        ToolsEntrySpec(
          id: 'dns',
          title: appLocalizations.dnsTitle,
          description: appLocalizations.dnsEntryDesc,
          keywords: const ['dns', 'nameserver', 'hosts', 'fakeip', '域名', '解析'],
          builder: (context) => ListItem.open(
            leading: const Icon(Icons.dns),
            title: Text(appLocalizations.dnsTitle),
            subtitle: Text(appLocalizations.dnsEntryDesc),
            widget: const DnsPage(),
          ),
          pageBuilder: (_) => const DnsPage(),
        ),
        ToolsEntrySpec(
          id: 'rules_scripts',
          title: appLocalizations.rulesAndScripts,
          description: appLocalizations.rulesAndScriptsDesc,
          keywords: const ['rule', 'rules', 'script', '规则', '脚本'],
          builder: (context) => ListItem.open(
            leading: const Icon(Icons.alt_route),
            title: Text(appLocalizations.rulesAndScripts),
            subtitle: Text(appLocalizations.rulesAndScriptsDesc),
            widget: const RulesScriptsPage(),
          ),
          pageBuilder: (_) => const RulesScriptsPage(),
        ),
        ToolsEntrySpec(
          id: 'on_demand',
          title: appLocalizations.onDemand,
          description: appLocalizations.onDemandDesc,
          keywords: const ['on demand', 'ssid', 'wifi', '按需'],
          builder: (context) => ListItem.open(
            leading: const Icon(Icons.ssid_chart, fontWeight: FontWeight.w900),
            title: Text(appLocalizations.onDemand),
            subtitle: Text(appLocalizations.onDemandDesc),
            widget: const OnDemandView(),
          ),
          pageBuilder: (_) => const OnDemandView(),
        ),
        if (system.isAndroid)
          ToolsEntrySpec(
            id: 'zerotier',
            title: appLocalizations.zeroTierGroup,
            description: appLocalizations.zeroTierEntryDesc,
            keywords: const ['zerotier', 'zt', 'network id', '组网', '内网'],
            builder: (context) => ListItem.open(
              leading: const Icon(Icons.hub_outlined),
              title: Text(appLocalizations.zeroTierGroup),
              subtitle: Text(appLocalizations.zeroTierEntryDesc),
              widget: const ZeroTierView(),
            ),
            pageBuilder: (_) => const ZeroTierView(),
          ),
        if (system.isAndroid)
          ToolsEntrySpec(
            id: 'access_control',
            title: appLocalizations.accessControl,
            description: appLocalizations.accessControlDesc,
            keywords: const [
              'access control',
              'vpn',
              'app',
              'whitelist',
              'blacklist',
              '访问控制',
              '白名单',
              '黑名单',
            ],
            builder: (context) => ListItem.open(
              leading: const Icon(Icons.view_list),
              title: Text(appLocalizations.accessControl),
              subtitle: Text(appLocalizations.accessControlDesc),
              widget: const AccessView(),
            ),
            pageBuilder: (_) => const AccessView(),
          ),
      ],
    ),
    ToolsGroupSpec(
      id: 'diagnostics',
      title: appLocalizations.toolsGroupDiagnostics,
      entries: [
        ToolsEntrySpec(
          id: 'logs_center',
          title: appLocalizations.logsCenter,
          description: appLocalizations.logsCenterDesc,
          keywords: const [
            'log',
            'logs',
            'export',
            'upload',
            'share',
            '日志',
            '导出',
            '上传',
            '分享',
          ],
          builder: (context) => ListItem.open(
            leading: const Icon(Icons.adb),
            title: Text(appLocalizations.logsCenter),
            subtitle: Text(appLocalizations.logsCenterDesc),
            widget: const LogsView(),
          ),
          pageBuilder: (_) => const LogsView(),
        ),
        if (isMobileView) ...[
          ToolsEntrySpec(
            id: 'requests',
            title: appLocalizations.requests,
            description: appLocalizations.requestsDesc,
            keywords: const ['requests', 'history', '请求', '记录'],
            builder: (context) => ListItem.open(
              leading: const Icon(Icons.view_timeline),
              title: Text(appLocalizations.requests),
              subtitle: Text(appLocalizations.requestsDesc),
              widget: const RequestsView(),
            ),
            pageBuilder: (_) => const RequestsView(),
          ),
          ToolsEntrySpec(
            id: 'connections',
            title: appLocalizations.connections,
            description: appLocalizations.connectionsDesc,
            keywords: const ['connections', '连接'],
            builder: (context) => ListItem.open(
              leading: const Icon(Icons.ballot),
              title: Text(appLocalizations.connections),
              subtitle: Text(appLocalizations.connectionsDesc),
              widget: const ConnectionsView(),
            ),
            pageBuilder: (_) => const ConnectionsView(),
          ),
        ],
        if (system.isAndroid)
          ToolsEntrySpec(
            id: 'crash_diagnostics',
            title: appLocalizations.crashDiagnostics,
            description: appLocalizations.crashDiagnosticsDesc,
            keywords: const ['crash', '崩溃'],
            builder: (context) => ListItem.open(
              leading: const Icon(Icons.bug_report_outlined),
              title: Text(appLocalizations.crashDiagnostics),
              subtitle: Text(appLocalizations.crashDiagnosticsDesc),
              widget: const CrashDiagnosticsPage(),
            ),
            pageBuilder: (_) => const CrashDiagnosticsPage(),
          ),
      ],
    ),
    ToolsGroupSpec(
      id: 'appearance',
      title: appLocalizations.toolsGroupAppearance,
      entries: [
        ToolsEntrySpec(
          id: 'theme',
          title: appLocalizations.theme,
          description: appLocalizations.themeDesc,
          keywords: const ['theme', 'dark', 'color', '主题', '深色', '配色'],
          builder: (context) => const _ThemeItem(),
          pageBuilder: (_) => const ThemeView(),
        ),
        ToolsEntrySpec(
          id: 'language',
          title: appLocalizations.language,
          keywords: const ['language', 'locale', '语言'],
          builder: (context) => const _LocaleItem(),
        ),
        ToolsEntrySpec(
          id: 'ui_layout',
          title: appLocalizations.uiLayout,
          description: appLocalizations.uiLayoutEntryDesc,
          keywords: const ['layout', 'ui', 'json', '布局'],
          builder: (context) => const _UiLayoutItem(),
          pageBuilder: (_) => const UiLayoutView(),
        ),
      ],
    ),
    ToolsGroupSpec(
      id: 'app_behavior',
      entries: [
        ToolsEntrySpec(
          id: 'app_behavior',
          title: appLocalizations.appBehavior,
          description: appLocalizations.appBehaviorDesc,
          keywords: const [
            'behavior',
            'startup',
            'update',
            '应用行为',
            '启动',
            '退出',
            '更新',
          ],
          builder: (context) => ListItem.open(
            leading: const Icon(Icons.tune),
            title: Text(appLocalizations.appBehavior),
            subtitle: Text(appLocalizations.appBehaviorDesc),
            widget: const ApplicationSettingView(),
          ),
          pageBuilder: (_) => const ApplicationSettingView(),
        ),
      ],
    ),
    ToolsGroupSpec(
      id: 'data_backup',
      title: appLocalizations.toolsGroupDataBackup,
      entries: [
        ToolsEntrySpec(
          id: 'backup',
          title: appLocalizations.backupAndRestore,
          description: appLocalizations.backupAndRestoreDesc,
          keywords: const ['backup', 'restore', 'webdav', '备份', '恢复'],
          builder: (context) => const _BackupItem(),
          pageBuilder: (_) => const BackupAndRestore(),
        ),
      ],
    ),
    ToolsGroupSpec(
      id: 'about',
      title: appLocalizations.about,
      entries: [
        ToolsEntrySpec(
          id: 'version_info',
          title: appLocalizations.versionAndInfo,
          description: appLocalizations.versionAndInfoDesc,
          keywords: const ['about', 'version', 'update', '关于', '版本'],
          builder: (context) => ListItem.open(
            leading: const Icon(Icons.info),
            title: Text(appLocalizations.versionAndInfo),
            subtitle: Text(appLocalizations.versionAndInfoDesc),
            widget: const AboutView(),
          ),
          pageBuilder: (_) => const AboutView(),
        ),
        ToolsEntrySpec(
          id: 'disclaimer',
          title: appLocalizations.disclaimer,
          keywords: const ['disclaimer', '免责声明'],
          builder: (context) => const _DisclaimerItem(),
        ),
        if (enableDeveloperMode)
          ToolsEntrySpec(
            id: 'developer',
            title: appLocalizations.developerMode,
            keywords: const ['developer', 'debug', '开发者'],
            builder: (context) => const _DeveloperItem(),
            pageBuilder: (_) => const DeveloperView(),
          ),
      ],
    ),
  ];
}

class _LocaleItem extends ConsumerWidget {
  const _LocaleItem();

  String _getLocaleString(BuildContext context, Locale? locale) {
    if (locale == null) {
      return context.appLocalizations.defaultText;
    }
    return Intl.message(locale.toString());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(
      appSettingProvider.select((state) => state.locale),
    );
    final subTitle = locale ?? context.appLocalizations.defaultText;
    final currentLocale = utils.getLocaleForString(locale);
    return ListItem<Locale?>.options(
      leading: const Icon(Icons.language_outlined),
      title: Text(context.appLocalizations.language),
      subtitle: Text(Intl.message(subTitle)),
      dialogTitle: context.appLocalizations.language,
      options: [null, ...AppLocalizations.delegate.supportedLocales],
      onChanged: (Locale? locale) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(locale: locale?.toString()));
      },
      textBuilder: (locale) => _getLocaleString(context, locale),
      value: currentLocale,
    );
  }
}

class _ThemeItem extends StatelessWidget {
  const _ThemeItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const Icon(Icons.style),
      title: Text(context.appLocalizations.theme),
      subtitle: Text(context.appLocalizations.themeDesc),
      widget: const ThemeView(),
    );
  }
}

class _UiLayoutItem extends StatelessWidget {
  const _UiLayoutItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const Icon(Icons.dashboard_customize_outlined),
      title: Text(context.appLocalizations.uiLayout),
      subtitle: Text(context.appLocalizations.uiLayoutEntryDesc),
      widget: const UiLayoutView(),
    );
  }
}

class _BackupItem extends StatelessWidget {
  const _BackupItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const Icon(Icons.cloud_sync),
      title: Text(context.appLocalizations.backupAndRestore),
      subtitle: Text(context.appLocalizations.backupAndRestoreDesc),
      widget: const BackupAndRestore(),
    );
  }
}

class _DisclaimerItem extends ConsumerWidget {
  const _DisclaimerItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListItem(
      leading: const Icon(Icons.gavel),
      title: Text(context.appLocalizations.disclaimer),
      onTap: () async {
        final isDisclaimerAccepted = await globalState.showDisclaimer();
        if (!isDisclaimerAccepted) {
          await ref.read(systemActionProvider.notifier).handleExit();
        }
      },
    );
  }
}

class _DeveloperItem extends StatelessWidget {
  const _DeveloperItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const Icon(Icons.developer_board),
      title: Text(context.appLocalizations.developerMode),
      widget: const DeveloperView(),
    );
  }
}
