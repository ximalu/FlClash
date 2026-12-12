import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/log_library.dart';
import 'package:fl_clash/providers/network.dart';
import 'package:fl_clash/providers/zt_logs.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CloseConnectionsItem extends ConsumerWidget {
  const CloseConnectionsItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final appLocalizations = context.appLocalizations;
    final closeConnections = ref.watch(
      appSettingProvider.select((state) => state.closeConnections),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.autoCloseConnections),
      subtitle: Text(appLocalizations.autoCloseConnectionsDesc),
      value: closeConnections,
      onChanged: (value) async {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(closeConnections: value));
      },
    );
  }
}

class UsageItem extends ConsumerWidget {
  const UsageItem({super.key});

  @override
  Widget build(BuildContext context, ref) {
    final appLocalizations = context.appLocalizations;
    final onlyStatisticsProxy = ref.watch(
      appSettingProvider.select((state) => state.onlyStatisticsProxy),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.onlyStatisticsProxy),
      subtitle: Text(appLocalizations.onlyStatisticsProxyDesc),
      value: onlyStatisticsProxy,
      onChanged: (bool value) async {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(onlyStatisticsProxy: value));
      },
    );
  }
}

class MinimizeItem extends ConsumerWidget {
  const MinimizeItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final minimizeOnExit = ref.watch(
      appSettingProvider.select((state) => state.minimizeOnExit),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.minimizeOnExit),
      subtitle: Text(appLocalizations.minimizeOnExitDesc),
      value: minimizeOnExit,
      onChanged: (bool value) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(minimizeOnExit: value));
      },
    );
  }
}

class AutoLaunchItem extends ConsumerWidget {
  const AutoLaunchItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final autoLaunch = ref.watch(
      appSettingProvider.select((state) => state.autoLaunch),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.autoLaunch),
      subtitle: Text(appLocalizations.autoLaunchDesc),
      value: autoLaunch,
      onChanged: (bool value) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(autoLaunch: value));
      },
    );
  }
}

class SilentLaunchItem extends ConsumerWidget {
  const SilentLaunchItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final silentLaunch = ref.watch(
      appSettingProvider.select((state) => state.silentLaunch),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.silentLaunch),
      subtitle: Text(appLocalizations.silentLaunchDesc),
      value: silentLaunch,
      onChanged: (bool value) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(silentLaunch: value));
      },
    );
  }
}

/// 启动偏好：打开 App 时是否恢复上次的 VPN 状态。
///
/// 为什么不用 `AppSetting.autoRun`：那个字段全仓库没有任何消费点（死开关），
/// 且名字含糊（“自动运行”到底指内核还是 VPN）。启动偏好属于“意图层”，
/// 统一存 network.json，和总开关/出口偏好放在一起。
///
/// 开机自动开启**不**走这个开关：那由 Android 系统的「始终开启的 VPN」控制，
/// 系统开机后直接发 VPN_START_REQUESTED（见 ServiceBroadcastReceiver）。
class NetworkStartupItem extends ConsumerWidget {
  const NetworkStartupItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final restoreOnLaunch = ref.watch(
      networkStateProvider.select((state) => state.restoreOnLaunch),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.startupRestore),
      subtitle: Text(appLocalizations.startupRestoreDesc),
      value: restoreOnLaunch,
      onChanged: (bool value) {
        ref
            .read(networkStateProvider.notifier)
            .setRestoreOnLaunch(value);
      },
    );
  }
}

class HiddenItem extends ConsumerWidget {
  const HiddenItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final hidden = ref.watch(
      appSettingProvider.select((state) => state.hidden),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.exclude),
      subtitle: Text(appLocalizations.excludeDesc),
      value: hidden,
      onChanged: (value) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(hidden: value));
      },
    );
  }
}

class AnimateTabItem extends ConsumerWidget {
  const AnimateTabItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final isAnimateToPage = ref.watch(
      appSettingProvider.select((state) => state.isAnimateToPage),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.tabAnimation),
      subtitle: Text(appLocalizations.tabAnimationDesc),
      value: isAnimateToPage,
      onChanged: (value) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(isAnimateToPage: value));
      },
    );
  }
}

class OpenLogsItem extends ConsumerWidget {
  const OpenLogsItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final openLogs = ref.watch(
      appSettingProvider.select((state) => state.openLogs),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.logcat),
      subtitle: Text(appLocalizations.logcatDesc),
      value: openLogs,
      onChanged: (bool value) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(openLogs: value));
      },
    );
  }
}

/// ZeroTier 日志开关（2026-11-27）。
///
/// 与上面「日志捕获」并列但独立：关掉 mihomo 日志后，ZT 事件仍会到达界面
/// （core 走独立的 ztLog 事件，不经过 mihomo 的日志订阅与等级过滤）。
/// 副标题必须写明「诊断文件始终记录」—— 否则用户会以为关了开关就不写盘了。
class ZeroTierLogItem extends ConsumerWidget {
  const ZeroTierLogItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final enabled = ref.watch(ztLogEnabledProvider);
    return ListItem.toggle(
      title: Text(appLocalizations.zeroTierLog),
      subtitle: Text(appLocalizations.zeroTierLogDesc),
      value: enabled,
      onChanged: (bool value) {
        ref.read(ztLogEnabledProvider.notifier).setEnabled(value);
      },
    );
  }
}

/// 日志容量（2026-12-12）：9 档上限 + 占用/覆盖状态行。
///
/// 状态行三个数字全部来自 Go 的 `logStats`（只读、不触发清理）：
/// 已用（live + 日包）、上限（Go 钳制后的生效值）、覆盖（有日包的天数）。
/// 改档只影响**后续打开的管线**（热改要重开正在写的文件句柄），
/// 所以文案必须写明「下次连接 VPN 生效」，不能让用户以为立刻腾出了空间。
class LogLibraryItem extends ConsumerWidget {
  const LogLibraryItem({super.key});

  static String _size(int bytes) {
    if (bytes <= 0) return '0 MB';
    final mib = bytes / (1 << 20);
    if (mib >= 100) return '${mib.round()} MB';
    return '${mib.toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(logLibraryProvider);
    final limitBytes = state.limitBytes > 0
        ? state.limitBytes
        : state.budgetMiB << 20;
    final subtitle = StringBuffer(
      '已用 ${_size(state.usedBytes)} / 上限 ${_size(limitBytes)}',
    );
    final coverage = state.coverageLabel;
    if (coverage != null) {
      subtitle.write(' · 覆盖 $coverage');
    }
    if (state.exceeded) {
      subtitle.write(' · 超出上限：下次归档会删最旧日包');
    }
    if (state.error != null) {
      subtitle.write(' · 统计暂不可用');
    }
    return ListItem(
      title: const Text('日志容量'),
      subtitle: Text(subtitle.toString()),
      trailing: Text('${state.budgetMiB} MB'),
      onTap: () => _showBudgetDialog(context, ref),
    );
  }

  Future<void> _showBudgetDialog(BuildContext context, WidgetRef ref) async {
    // 打开设置时刷新一次统计：占用是“当下”的事实，不能拿上次启动的快照糊弄。
    unawaited(ref.read(logLibraryProvider.notifier).refresh());
    final initial = logBudgetStepsMiB.indexOf(
      ref.read(logLibraryProvider).budgetMiB,
    );
    var index = initial < 0 ? logBudgetDefaultIndex : initial;
    final saved = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('日志容量上限'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${logBudgetStepsMiB[index]} MB',
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              Slider(
                value: index.toDouble(),
                min: 0,
                max: (logBudgetStepsMiB.length - 1).toDouble(),
                divisions: logBudgetStepsMiB.length - 1,
                label: '${logBudgetStepsMiB[index]} MB',
                onChanged: (value) => setState(() => index = value.round()),
              ),
              const SizedBox(height: 8),
              const Text(
                '容量是唯一会删数据的原因：超出上限时删最旧的日包（先删最旧整天，'
                '不按天数硬删）。改了立刻保存，但当前已打开的网络仍按旧上限，'
                '下次连接 VPN 才生效。',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, index),
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
    if (saved == null || !context.mounted) return;
    await ref.read(logLibraryProvider.notifier).setBudgetMiB(
      logBudgetStepsMiB[saved],
    );
    if (!context.mounted) return;
    context.showNotifier('已保存：下次连接 VPN 生效');
  }
}

/// 自动上传（默认关）：勾了且已配 WebDAV 时，每天把上一整天的日包自动推上去。
///
/// 副标题必须写清两道门（开关 + WebDAV），否则用户会以为“打开就一定在传”。
class LogAutoUploadItem extends ConsumerWidget {
  const LogAutoUploadItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(logAutoUploadProvider);
    return ListItem.toggle(
      title: const Text('自动上传日志'),
      subtitle: const Text(
        '默认关闭。开启且已绑定 WebDAV 时，每天把上一整天的日包自动上传（失败 30 分钟后重试）',
      ),
      value: enabled,
      onChanged: (value) => ref
          .read(logAutoUploadProvider.notifier)
          .setEnabled(value),
    );
  }
}

/// 详细日志开关（规格 D-40，2026-12-12）。
///
/// 两档必须有可观测差异，否则就是假开关：brief 只有 1 s 聚合；detail 额外
/// 落逐条 sendto 失败（端点 + errno，≈40 条/s 上限）。Go 只在打开管线时读 →
/// 文案写明“下次连接 VPN 生效”。
class LogVerbosityItem extends ConsumerWidget {
  const LogVerbosityItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(logVerbosityProvider);
    return ListItem.toggle(
      title: const Text('详细日志'),
      subtitle: const Text(
        '默认关闭。开启后额外记录每一条发送失败（端点 + errno），用于回答“为什么失败”；'
        '占用会更大。下次连接 VPN 生效。',
      ),
      value: level == 'detail',
      onChanged: (value) => ref
          .read(logVerbosityProvider.notifier)
          .setLevel(value ? 'detail' : 'brief'),
    );
  }
}

class CrashlyticsItem extends ConsumerWidget {
  const CrashlyticsItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final crashlytics = ref.watch(
      appSettingProvider.select((state) => state.crashlytics),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.crashlytics),
      subtitle: Text(appLocalizations.crashlyticsTip),
      value: crashlytics,
      onChanged: (bool value) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(crashlytics: value));
      },
    );
  }
}

// FlClashTier: 崩溃日志导出入口（方案 A，2026-08-15）
class ExportCrashLogItem extends ConsumerWidget {
  const ExportCrashLogItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    return ListItem(
      title: const Text('导出崩溃日志'),
      subtitle: const Text('查看/复制本地崩溃日志，便于反馈问题'),
      onTap: () async {
        final crashFiles = await system.listCrashFiles();
        final logPath = await system.logDirPath();
        final logText = await system.exportCrashLog();
        if (context.mounted) {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('崩溃日志'),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('位置: $logPath'),
                    const SizedBox(height: 8),
                    Text('崩溃文件: ${crashFiles.isEmpty ? "无" : crashFiles.join("\n")}'),
                    const SizedBox(height: 8),
                    Text(
                      '日志长度: ${logText.length} 字符',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      logText.length > 2000 ? '${logText.substring(0, 2000)}...' : logText,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    // 复制到剪贴板
                    final data = ClipboardData(text: logText);
                    Clipboard.setData(data);
                    Navigator.of(ctx).pop();
                    globalState.showMessage(
                      title: '已复制',
                      message: TextSpan(text: '崩溃日志已复制到剪贴板（${logText.length} 字符）'),
                    );
                  },
                  child: const Text('复制全部'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(appLocalizations.cancel),
                ),
              ],
            ),
          );
        }
      },
    );
  }
}

class AutoCheckUpdateItem extends ConsumerWidget {
  const AutoCheckUpdateItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final autoCheckUpdate = ref.watch(
      appSettingProvider.select((state) => state.autoCheckUpdate),
    );
    return ListItem.toggle(
      title: Text(appLocalizations.autoCheckUpdate),
      subtitle: Text(appLocalizations.autoCheckUpdateDesc),
      value: autoCheckUpdate,
      onChanged: (bool value) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(autoCheckUpdate: value));
      },
    );
  }
}

/// FlClashTier M1: ZeroTier 设置已移至独立栏目（lib/views/zerotier.dart）。
class ApplicationSettingView extends StatelessWidget {
  const ApplicationSettingView({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Widget> items = [
      const MinimizeItem(),
      if (system.isDesktop) ...[
        const AutoLaunchItem(),
        const SilentLaunchItem(),
      ],
      const NetworkStartupItem(),
      if (system.isAndroid) ...[
        const HiddenItem(),
      ],
      const AnimateTabItem(),
      const OpenLogsItem(),
      const ZeroTierLogItem(),
      if (system.isAndroid) const LogLibraryItem(),
      if (system.isAndroid) const LogAutoUploadItem(),
      if (system.isAndroid) const LogVerbosityItem(),
      const CloseConnectionsItem(),
      const UsageItem(),
      if (system.isAndroid) const CrashlyticsItem(),
      if (system.isAndroid) const ExportCrashLogItem(),
      const AutoCheckUpdateItem(),
    ];
    return BaseScaffold(
      title: context.appLocalizations.application,
      body: ListView.separated(
        itemBuilder: (_, index) {
          final item = items[index];
          return item;
        },
        separatorBuilder: (_, _) {
          return const Divider(height: 0);
        },
        itemCount: items.length,
      ),
    );
  }
}
