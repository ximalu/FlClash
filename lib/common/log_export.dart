import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/datetime.dart';
import 'package:fl_clash/common/file.dart';
import 'package:fl_clash/common/live_segments.dart';
import 'package:fl_clash/common/log_cursor.dart';
import 'package:fl_clash/common/task.dart';
import 'package:fl_clash/models/models.dart';

/// 导出包构建（2026-12-12 从 `logs.dart` 抽出）。
///
/// 抽出的唯一理由：**可测试**。以前 `_buildExportFile` 是 widget 私有方法，
/// 任何“导出对不对”的验证只能测纯函数，测不到真实 gzip / 真实文件。
/// 现在这里是纯 IO + 纯字符串；widget 只负责 picker / 分享 / 上传 / 游标提交。
/// 行为保持不变（header 字段与顺序、文件名、保留份数、游标语义）。
class ExportAux {
  ExportAux(this.name, this.title, this.text);

  final String name;
  final String title;
  final String text;

  String summaryLine() {
    final (first, last) = _scanRange();
    return 'aux: $name bytes=${utf8.encode(text).length} '
        'lines=${const LineSplitter().convert(text).length} '
        'first=$first last=$last';
  }

  (String, String) _scanRange() {
    String? first;
    String? last;
    for (final line in const LineSplitter().convert(text)) {
      final ts = _timestampOf(line);
      if (ts == null) continue;
      first ??= ts;
      last = ts;
    }
    return (first ?? '-', last ?? '-');
  }

  String? _timestampOf(String line) {
    final linePrefix = RegExp(
      r'^(\nd{4}-\nd{2}-\nd{2}[ T]\nd{2}:\nd{2}:\nd{2}(?:.\nd+)?(?:Z|[+-]\nd{2}:?\nd{2})?)',
    ).firstMatch(line);
    if (linePrefix != null) return linePrefix.group(1);
    final jsonTs = RegExp(r'"t"\ns*:\ns*"([^"]+)"').firstMatch(line);
    return jsonTs?.group(1);
  }
}

/// 导出头里的时区标注：`+08:00 (480 min)`。
String tzOffsetLabel(DateTime now) {
  final minutes = now.timeZoneOffset.inMinutes;
  final abs = minutes.abs();
  final sign = minutes < 0 ? '-' : '+';
  String two(int v) => v.toString().padLeft(2, '0');
  return '$sign${two(abs ~/ 60)}:${two(abs % 60)} ($minutes min)';
}

class ExportRequest {
  const ExportRequest({
    required this.homeDir,
    required this.scopeName,
    required this.bufferLogs,
    required this.aux,
    required this.fromUtc,
    required this.toUtc,
    required this.offsetMin,
    required this.verbosity,
    required this.appVersion,
    required this.packageName,
    required this.platform,
    required this.exportedAt,
    required this.cursor,
    this.keepFiles = 10,
  });

  final String homeDir;
  final String scopeName;
  final List<Log> bufferLogs;
  final List<ExportAux> aux;
  final DateTime fromUtc;
  final DateTime toUtc;
  final int offsetMin;
  final String verbosity;
  final String appVersion;
  final String packageName;
  final String platform;
  final DateTime exportedAt;
  final ExportCursor cursor;
  final int keepFiles;
}

class ExportResult {
  const ExportResult({
    required this.file,
    required this.header,
    required this.segments,
    required this.baseCursor,
    required this.unverified,
  });

  final File file;
  final String header;
  final List<DeliveredSegment> segments;
  final ExportCursor baseCursor;
  final List<String> unverified;
}

/// 组装导出头（纯函数：测试可直接断言每一行）。
String buildExportHeader(ExportRequest req, List<DeliveredSegment> live) {
  final buffer = StringBuffer()
    ..writeln('===== FlClashTier log export =====')
    ..writeln('appVersion: ${req.appVersion}')
    ..writeln('packageName: ${req.packageName}')
    ..writeln('exportedAt: ${req.exportedAt.showFull}')
    ..writeln('scope: ${req.scopeName}')
    ..writeln('platform: ${req.platform}')
    ..writeln('tzOffset: ${tzOffsetLabel(req.exportedAt)}')
    ..writeln('bufferEntries: ${req.bufferLogs.length}');
  if (req.bufferLogs.isNotEmpty) {
    buffer
      ..writeln('bufferFirst: ${req.bufferLogs.first.dateTime}')
      ..writeln('bufferLast: ${req.bufferLogs.last.dateTime}');
  }
  buffer.writeln('auxCount: ${req.aux.length}');
  for (final aux in req.aux) {
    buffer.writeln(aux.summaryLine());
  }
  buffer.writeln('logFormatVersion: 3');
  buffer.writeln('logVerbosity: ${req.verbosity}');
  buffer.writeln('exportSince: ${req.cursor.isEmpty ? 'last-12h' : 'cursor'}');
  for (final e in req.cursor.streams.entries) {
    buffer.writeln('cursorFrom: ${e.key} ${e.value.seg} line=${e.value.line}');
  }
  final unverified = live
      .where((d) => d.segment.unverified)
      .map((d) => d.segment.name)
      .toList(growable: false);
  if (unverified.isNotEmpty) {
    buffer.writeln('unverifiedSegments: ${unverified.join(',')}');
  }
  buffer.writeln('liveCount: ${live.length}');
  for (final d in live) {
    final seg = d.segment;
    final (first, last) = seg.range;
    buffer.writeln(
      'live: ${seg.name} bytes=${seg.bytes} first=$first last=$last '
      'fromLine=${d.startLine}',
    );
  }
  buffer.writeln('===== end of header =====');
  return buffer.toString();
}

/// 构建一次默认导出（明文 → 真实 gzip）。游标**不在这里推进**。
Future<ExportResult> buildExport(ExportRequest req) async {
  final liveSegments = await collectLiveSegments(
    Directory('${req.homeDir}/logs/live'),
    fromUtc: req.fromUtc,
    toUtc: req.toUtc,
    offsetMin: req.offsetMin,
  );
  final delivered = trimDelivered(liveSegments, req.cursor);
  final header = buildExportHeader(req, delivered);

  var logString = header;
  logString += await encodeLogsTask(req.bufferLogs);
  for (final aux in req.aux) {
    logString += '\n\n===== ${aux.title} =====\n${aux.text}';
  }
  for (final seg in delivered) {
    logString += '\n\n===== live: ${seg.segment.name} =====\n${seg.segment.text}';
  }

  final exportDir = Directory('${req.homeDir}/logs/export');
  await exportDir.create(recursive: true);
  final now = req.exportedAt;
  String two(int v) => v.toString().padLeft(2, '0');
  final stamp =
      '${now.year}${two(now.month)}${two(now.day)}'
      '_${two(now.hour)}${two(now.minute)}${two(now.second)}';
  final plain = File('${exportDir.path}/.FlClashTier_$stamp.log');
  await plain.safeWriteAsString(logString);
  final gzFile = File('${exportDir.path}/FlClashTier_$stamp.log.gz');
  if (await gzFile.exists()) {
    await gzFile.safeDelete();
  }
  await plain.openRead().transform(gzip.encoder).pipe(gzFile.openWrite());
  await plain.safeDelete();
  await pruneExportDir(exportDir, req.keepFiles);
  return ExportResult(
    file: gzFile,
    header: header,
    segments: delivered,
    baseCursor: req.cursor,
    unverified: delivered
        .where((d) => d.segment.unverified)
        .map((d) => d.segment.name)
        .toList(growable: false),
  );
}

/// 按天构建日包：已存在就直接用；**不推进游标**（重取历史，不是增量交付）。
Future<File?> buildArchive({
  required String homeDir,
  required DateTime localDay,
  required int offsetMin,
  required String verbosity,
  required String appVersion,
  required String packageName,
  required String platform,
  required DateTime exportedAt,
}) async {
  String two(int v) => v.toString().padLeft(2, '0');
  final day =
      '${localDay.year.toString().padLeft(4, '0')}-${two(localDay.month)}-${two(localDay.day)}';
  final existing = File('$homeDir/logs/archive/$day.log.gz');
  if (await existing.exists() && await existing.length() > 0) {
    return existing;
  }
  final segs = await collectDaySegments(
    Directory('$homeDir/logs/live'),
    localDay,
    offsetMin: offsetMin,
  );
  if (segs.isEmpty) return null;
  final b = StringBuffer()
    ..writeln('===== FlClashTier log export =====')
    ..writeln('appVersion: $appVersion')
    ..writeln('packageName: $packageName')
    ..writeln('exportedAt: ${exportedAt.showFull}')
    ..writeln('scope: archive')
    ..writeln('platform: $platform')
    ..writeln('tzOffset: ${tzOffsetLabel(exportedAt)}')
    ..writeln('archiveDate: $day')
    ..writeln('logFormatVersion: 3')
    ..writeln('logVerbosity: $verbosity');
  final unverified = segs
      .where((s) => s.unverified)
      .map((s) => s.name)
      .toList(growable: false);
  if (unverified.isNotEmpty) {
    b.writeln('unverifiedSegments: ${unverified.join(',')}');
  }
  b
    ..writeln('liveCount: ${segs.length}')
    ..writeln('exportTrigger: archive');
  for (final seg in segs) {
    final (first, last) = seg.range;
    b.writeln('live: ${seg.name} bytes=${seg.bytes} first=$first last=$last');
  }
  b.writeln('===== end of header =====');
  for (final seg in segs) {
    b.write('\n\n===== live: ${seg.name} =====\n${seg.text}');
  }

  final exportDir = Directory('$homeDir/logs/export');
  await exportDir.create(recursive: true);
  final plain = File('${exportDir.path}/.FlClashTier-archive-$day.log');
  await plain.safeWriteAsString(b.toString());
  final gz = File('${exportDir.path}/FlClashTier-archive-$day.log.gz');
  if (await gz.exists()) {
    await gz.safeDelete();
  }
  await plain.openRead().transform(gzip.encoder).pipe(gz.openWrite());
  await plain.safeDelete();
  return gz;
}

/// 导出包只留最近 [keep] 份（默认 10），更旧的自动删除。
Future<void> pruneExportDir(Directory dir, int keep) async {
  try {
    final gzs = (await dir.list().toList())
        .whereType<File>()
        .where((f) => f.path.endsWith('.log.gz'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    while (gzs.length > keep) {
      await gzs.removeAt(0).safeDelete();
    }
  } catch (_) {}
}
