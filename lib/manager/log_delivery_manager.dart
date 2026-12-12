import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/dav_client.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/state.dart';

/// 最近一次交付（分享 / 保存 / 上传）的结果。
///
/// 用户侧只需要两个事实：**成没成、什么时候**。文件与错误串是给
/// 「失败后可重试」用的，不显示全文就只显示文件名。
class LogDeliveryRecord {
  /// share | save | upload | archive-upload | auto-upload
  final String kind;
  final String file;
  final int size;
  final DateTime at;
  final bool ok;
  final String? error;

  const LogDeliveryRecord({
    required this.kind,
    required this.file,
    required this.size,
    required this.at,
    required this.ok,
    this.error,
  });

  String encode() => json.encode({
    'kind': kind,
    'file': file,
    'size': size,
    'at': at.toUtc().toIso8601String(),
    'ok': ok,
    if (error != null) 'error': error,
  });

  static LogDeliveryRecord? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final data = json.decode(raw);
      if (data is! Map) return null;
      final at = DateTime.tryParse('${data['at']}');
      if (at == null) return null;
      return LogDeliveryRecord(
        kind: '${data['kind']}',
        file: '${data['file']}',
        size: data['size'] is num ? (data['size'] as num).toInt() : 0,
        at: at.toLocal(),
        ok: data['ok'] == true,
        error: data['error'] == null ? null : '${data['error']}',
      );
    } catch (_) {
      return null;
    }
  }
}

/// 日志交付层（2026-12-12）。
///
/// 职责只有两件：
///   1. 记「上次交付成没成」—— 日志页据此显示状态行并提供重试入口；
///   2. 自动上传（默认关）—— 把最近一个**已完成**且未上传过的日包推到 WebDAV。
///
/// 为什么不放在日志页：自动上传必须在没人打开页面时也能跑。Doze 里定时器
/// 不响，所以调度挂在 App 启动 + 每 30 min 的进程内定时器上（与日归档同一
/// 节拍）；失败不记录日期，下一轮重试。
class LogDeliveryManager {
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
    _running = true;
    try {
      await _autoUploadOnce();
    } catch (_) {
      // 调度层不打扰用户：失败已经在日志里（Go 侧 [ARCH] 与交付记录里）。
    } finally {
      _running = false;
    }
  }

  static Future<void> record(LogDeliveryRecord record) async {
    try {
      await Preferences().setLastLogDelivery(record.encode());
    } catch (_) {}
  }

  static Future<LogDeliveryRecord?> lastRecord() async {
    try {
      return LogDeliveryRecord.decode(await Preferences().getLastLogDelivery());
    } catch (_) {
      return null;
    }
  }

  /// 自动上传：目标 = 最近一个「日标签不是今天、且未上传过」的日包。
  ///
  /// 三道门：开关（默认关）→ WebDAV 已配置 → 日包确实存在且非空。
  /// 任何一道不过就直接返回：自动上传永远不能变成一个“失败重试风暴”。
  static Future<void> _autoUploadOnce() async {
    if (!await Preferences().getLogAutoUpload()) return;
    final dav = globalState.container.read(davSettingProvider);
    if (dav == null || dav.uri.trim().isEmpty || dav.user.trim().isEmpty) {
      return;
    }
    final now = DateTime.now();
    final home = await appPath.homeDirPath;
    final days = await availableArchiveDays(
      Directory('$home/logs/live'),
      archiveDir: Directory('$home/logs/archive'),
      offsetMin: now.timeZoneOffset.inMinutes,
    );
    String two(int v) => v.toString().padLeft(2, '0');
    final todayLabel =
        '${now.year.toString().padLeft(4, '0')}-${two(now.month)}-${two(now.day)}';
    final uploaded = await Preferences().getLogAutoUploadDay();
    String label(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
    final target = selectAutoUploadDay(
      days: days.map(label).toList(growable: false),
      todayLabel: todayLabel,
      uploadedLabel: uploaded,
    );
    if (target == null) return;
    final dayLabel = target;
    final file = File('$home/logs/archive/$dayLabel.log.gz');
    if (!await file.exists() || await file.length() == 0) return;
    final size = await file.length();
    try {
      await DAVClient(dav).uploadLog(
        file.path,
        '$appName-archive-$dayLabel.log.gz',
      );
      await Preferences().setLogAutoUploadDay(dayLabel);
      await record(
        LogDeliveryRecord(
          kind: 'auto-upload',
          file: '$appName-archive-$dayLabel.log.gz',
          size: size,
          at: DateTime.now(),
          ok: true,
        ),
      );
    } catch (e) {
      // 不记日期：30 分钟后重试。失败事实写进交付记录，日志页可见。
      await record(
        LogDeliveryRecord(
          kind: 'auto-upload',
          file: '$appName-archive-$dayLabel.log.gz',
          size: size,
          at: DateTime.now(),
          ok: false,
          error: '$e',
        ),
      );
    }
  }
}

/// 自动上传选日（纯逻辑，可测）。
///
/// 规则：只看**已完成**的日（不是今天）、且不早于/等于已上传日；
/// [days] 为降序日标签（`YYYY-MM-DD`）。返回 null 表示今天没有要传的。
String? selectAutoUploadDay({
  required List<String> days,
  required String todayLabel,
  String? uploadedLabel,
}) {
  for (final day in days) {
    if (day == todayLabel) continue; // 今天还没结束，不传
    if (uploadedLabel != null && day.compareTo(uploadedLabel) <= 0) {
      return null; // 已传到这一天，更旧的不必再传
    }
    return day;
  }
  return null;
}
