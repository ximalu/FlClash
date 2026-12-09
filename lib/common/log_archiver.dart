import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/package.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/state.dart';

/// 自动日归档的调度层。
///
/// 正确性全在 Go（`zerotier.ArchiveDays` → `logarchive.CatchUpReportOf`）：
/// 归档哪一天由**自然日**决定，与触发时刻无关；建包失败不删任何证据。
///
/// 这一层只负责「尽可能给它执行机会」：
///   - App 启动跑一次（懒补做：设备可能整天没开，Doze 里定时器也不响）；
///   - 运行期间每 30 分钟看一次，同一个本地日只成功跑一次；失败不标记，下一轮重试。
/// 不阻塞 UI、不影响网络；异常一律吞掉（Go 侧已经把结果写进 [ARCH] 日志）。
class LogArchiver {
  LogArchiver._();

  static DateTime? _lastSuccessDay;
  static Timer? _timer;
  static bool _running = false;

  static Future<void> start() async {
    await _run();
    _timer ??= Timer.periodic(
      const Duration(minutes: 30),
      (_) => unawaited(_run()),
    );
  }

  static Future<void> _run() async {
    if (_running) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_lastSuccessDay == today) return;
    _running = true;
    try {
      final info = globalState.packageInfo;
      final ok = await coreController.archiveDays(
        appVersion: info.fullVersion,
        platform:
            '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      );
      if (ok) _lastSuccessDay = today;
    } catch (_) {
      // 调度层不打扰用户，也不做天级放弃：下一轮（30 分钟后）再试。
    } finally {
      _running = false;
    }
  }
}
