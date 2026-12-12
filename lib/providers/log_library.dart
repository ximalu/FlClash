import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 日志容量档位（MiB），9 档 —— 对应设置页滑块的 9 个刻度。
///
/// 档位只在 UI 侧定义：Go 侧不写死档位，只做 8–512 MiB 的区间钳制
/// （`zerotier.SetLogBudget`）。这样以后加档不用动 Go，也不会出现
/// 「UI 说 96 MB、Go 按 64 MB 滚」这种两处各写一套的偏差。
const logBudgetStepsMiB = <int>[8, 16, 32, 64, 128, 192, 256, 384, 512];

/// 默认档位下标（64 MiB，与 Go 侧 `LogBudgetDefault` 一致）。
const logBudgetDefaultIndex = 3;

/// 日志库状态：容量上限 + 占用快照。
///
/// `limitBytes` 来自 Go（钳制后的生效值），`budgetMiB` 是用户的档位选择。
/// 正常两者一致；不一致只发生在「刚改完档、还没重开 VPN」这个窗口里 ——
/// 设置页副标题要把这一点写出来，不能让用户以为立刻生效。
class LogLibraryState {
  final bool loading;

  /// 用户选择的档位（MiB，已持久化）。
  final int budgetMiB;

  /// Go 侧实际生效的上限（字节）。0 = 还没拿到（core 未连上）。
  final int limitBytes;
  final int liveBytes;
  final int archiveBytes;

  /// 已有日包数量 = 可回溯天数（只有日包才代表“完整一天”）。
  final int archives;
  final String? oldestDay;
  final String? newestDay;
  final bool exceeded;

  /// 最近一次统计失败的原因（只给状态行用，不弹框）。
  final String? error;

  const LogLibraryState({
    this.loading = false,
    this.budgetMiB = 64,
    this.limitBytes = 0,
    this.liveBytes = 0,
    this.archiveBytes = 0,
    this.archives = 0,
    this.oldestDay,
    this.newestDay,
    this.exceeded = false,
    this.error,
  });

  int get usedBytes => liveBytes + archiveBytes;

  /// 覆盖区间：`12-08 至 12-12（5 天）`；没有日包时返回 null。
  String? get coverageLabel {
    final oldest = oldestDay;
    final newest = newestDay;
    if (oldest == null || newest == null || oldest.isEmpty) return null;
    return '$oldest 至 $newest（$archives 天）';
  }

  LogLibraryState clone({
    bool? loading,
    int? budgetMiB,
    int? limitBytes,
    int? liveBytes,
    int? archiveBytes,
    int? archives,
    String? oldestDay,
    String? newestDay,
    bool? exceeded,
    String? error,
  }) {
    return LogLibraryState(
      loading: loading ?? this.loading,
      budgetMiB: budgetMiB ?? this.budgetMiB,
      limitBytes: limitBytes ?? this.limitBytes,
      liveBytes: liveBytes ?? this.liveBytes,
      archiveBytes: archiveBytes ?? this.archiveBytes,
      archives: archives ?? this.archives,
      oldestDay: oldestDay ?? this.oldestDay,
      newestDay: newestDay ?? this.newestDay,
      exceeded: exceeded ?? this.exceeded,
      error: error ?? this.error,
    );
  }
}

/// 日志库状态控制器。
///
/// 只做三件事：把档位写进 go、读回占用快照、把结果留给设置页显示。
/// 统计失败不改任何东西（上层不弹框、不重试循环）：设置页打开时再刷一次即可。
class LogLibrary extends Notifier<LogLibraryState> {
  @override
  LogLibraryState build() {
    unawaited(_load());
    return const LogLibraryState(loading: true);
  }

  Future<void> _load() async {
    final mib = await Preferences().getLogBudgetMiB();
    if (ref.mounted) {
      state = state.clone(budgetMiB: mib);
    }
    await refresh();
  }

  /// 读一次占用快照（只读，不触发清理）。
  Future<void> refresh() async {
    try {
      final data = await coreController.logStats();
      if (!ref.mounted) return;
      if (data.isEmpty) {
        state = state.clone(loading: false, error: 'core 未连接');
        return;
      }
      state = state.clone(
        loading: false,
        limitBytes: _int(data['limitBytes']),
        liveBytes: _int(data['liveBytes']),
        archiveBytes: _int(data['archiveBytes']),
        archives: _int(data['archives']),
        oldestDay: (data['oldestDay'] as String?)?.trim(),
        newestDay: (data['newestDay'] as String?)?.trim(),
        exceeded: data['exceeded'] == true,
        error: null,
      );
    } catch (e) {
      if (ref.mounted) {
        state = state.clone(loading: false, error: '$e');
      }
    }
  }

  /// 改档位：先落盘，再推给 Go，最后刷新统计。
  ///
  /// Go 侧只改“后续构造的 Layout”，已打开的管线要到下次启动 VPN 才换预算；
  /// 因此这里不假装立刻生效 —— 返回值里生效上限仍是旧值，由 UI 说明。
  Future<void> setBudgetMiB(int mib) async {
    final clamped = logBudgetStepsMiB.contains(mib) ? mib : 64;
    state = state.clone(budgetMiB: clamped);
    await Preferences().setLogBudgetMiB(clamped);
    try {
      final applied = await coreController.setLogBudget(clamped << 20);
      if (applied > 0 && ref.mounted) {
        state = state.clone(limitBytes: applied);
      }
    } catch (_) {
      // core 未连接：预算已落盘，下次 CoreLib.start() 会重新推。
    }
    await refresh();
  }

  static int _int(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);
}

final logLibraryProvider = NotifierProvider<LogLibrary, LogLibraryState>(
  LogLibrary.new,
);

/// 自动上传开关（默认**关**）。
///
/// 开关 ≠ 同意：默认关；没配 WebDAV 时即使打开也不会传任何东西
/// （调度层会静静返回）。真正上传由 `LogDeliveryManager` 每 30 min 看一次。
class LogAutoUpload extends Notifier<bool> {
  @override
  bool build() {
    unawaited(_load());
    return false;
  }

  Future<void> _load() async {
    final value = await Preferences().getLogAutoUpload();
    if (ref.mounted) state = value;
  }

  Future<void> setEnabled(bool value) async {
    state = value;
    await Preferences().setLogAutoUpload(value);
  }
}

final logAutoUploadProvider = NotifierProvider<LogAutoUpload, bool>(
  LogAutoUpload.new,
);

/// 启动时把存量预算与设备时区推给 Go（失败静默：Go 侧保持默认）。
///
/// CoreLib.start() 已经会推一次；这个函数给 main() 兜底用 —— 首帧之前
/// core 可能还没连上，但那次失败不影响，VPN 启动时还会再推。
Future<void> pushLogSettingsToCore() async {
  final mib = await Preferences().getLogBudgetMiB();
  final offsetMin = DateTime.now().timeZoneOffset.inMinutes;
  try {
    await coreController.setLogBudget(mib << 20);
    await coreController.setLogTimezone(offsetMin);
  } catch (_) {}
}
