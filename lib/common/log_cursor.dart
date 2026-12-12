import 'dart:convert';

import 'live_segments.dart';

/// 导出游标：按流记「已交付到哪一卷的第几行」。
///
/// 为什么是位置而不是时间：导出包里每行都带 UTC 时间戳，但**行数才**是
/// 「交付没交付」的事实 —— 同一秒里可能挤出几十行，用时间戳切会把边界行
/// 重复或漏掉。位置型游标只在**交付成功**后前进（保存成功 / 上传回读校验通过），
/// 失败一律不动，否则一次网络错误就永久丢一段证据。
///
/// 按天导出（archive）**不**推进游标：那是重取历史，不是增量交付。
class SegmentCursor {
  final String seg;
  final int line;

  const SegmentCursor({required this.seg, required this.line});

  Map<String, Object?> toJson() => {'seg': seg, 'line': line};

  static SegmentCursor? fromJson(Object? value) {
    if (value is! Map) return null;
    final seg = value['seg'];
    final line = value['line'];
    if (seg is! String || seg.isEmpty) return null;
    if (line is! num || line < 0) return null;
    return SegmentCursor(seg: seg, line: line.toInt());
  }
}

class ExportCursor {
  final Map<String, SegmentCursor> streams;

  const ExportCursor([this.streams = const {}]);

  bool get isEmpty => streams.isEmpty;

  String encode() => json.encode({
    'version': 1,
    for (final e in streams.entries) e.key: e.value.toJson(),
  });

  static ExportCursor decode(String? raw) {
    if (raw == null || raw.isEmpty) return const ExportCursor();
    try {
      final data = json.decode(raw);
      if (data is! Map) return const ExportCursor();
      final streams = <String, SegmentCursor>{};
      for (final entry in data.entries) {
        if (entry.key == 'version') continue;
        final cursor = SegmentCursor.fromJson(entry.value);
        if (cursor != null) streams['${entry.key}'] = cursor;
      }
      return ExportCursor(streams);
    } catch (_) {
      // 游标坏了就当作没有：宁可重复交付一段，也不能永久丢行。
      return const ExportCursor();
    }
  }
}

/// 行计数口径：末尾换行**不算**一行（否则“最后一行还没写完”与“已经交付
/// 最后一行”会被当成同一种状态，下次导出就少一行）。裁剪与推进共用它。
List<String> segmentLines(String text) {
  if (text.isEmpty) return const [];
  final lines = text.split('\n');
  if (lines.last.isEmpty) lines.removeLast();
  return lines;
}

/// 裁剪后的分卷 + 它在原文件里的起始行号。
///
/// [startLine] 是为了推进游标时把「裁剪后的行数」还原成绝对行号 ——
/// 少了它，第二次导出会把游标写回裁剪偏移处，造成大面积重复交付。
class DeliveredSegment {
  final LiveSegment segment;
  final int startLine;
  final bool endedWithNewline;

  const DeliveredSegment({
    required this.segment,
    required this.startLine,
    required this.endedWithNewline,
  });
}

/// 裁掉已交付部分，返回本次要打包的分卷（保持升序，正文已裁剪）。
///
/// 三条规则：
///   1. 比游标卷更早的分卷 → 整卷跳过（已经交付过）；
///   2. 就是游标卷 → 从 `line` 行开始（含边界后的新行）；
///   3. 比游标卷更新 → 整卷都要。
/// 流没有游标（首次导出 / 刚清空过库）→ 整卷都要。
List<DeliveredSegment> trimDelivered(
  List<LiveSegment> segments,
  ExportCursor cursor,
) {
  final out = <DeliveredSegment>[];
  for (final seg in segments) {
    final endedWithNewline = seg.text.endsWith('\n');
    final pos = cursor.streams[seg.stream];
    if (pos == null || pos.seg.compareTo(seg.name) < 0) {
      out.add(
        DeliveredSegment(
          segment: seg,
          startLine: 0,
          endedWithNewline: endedWithNewline,
        ),
      );
      continue;
    }
    if (pos.seg.compareTo(seg.name) > 0) {
      continue; // 旧卷：已交付
    }
    final lines = segmentLines(seg.text);
    if (pos.line >= lines.length) continue; // 本卷也交付完了
    final rest = lines.sublist(pos.line);
    out.add(
      DeliveredSegment(
        segment: seg.withText(
          rest.isEmpty
              ? ''
              : '${rest.join('\n')}${endedWithNewline ? '\n' : ''}',
        ),
        startLine: pos.line,
        endedWithNewline: endedWithNewline,
      ),
    );
  }
  return out;
}

/// 交付成功后推进游标：每个流取**最后一卷的最后一行**（绝对行号）。
///
/// 输入可以不有序（列目录顺序不保证）；同一流内按分卷名取最大者，
/// 避免把游标退回旧卷 —— 退回就等于下次重复交付一整天的日志。
ExportCursor advanceCursor(
  ExportCursor cursor,
  List<DeliveredSegment> segments,
) {
  final streams = Map<String, SegmentCursor>.from(cursor.streams);
  for (final d in segments) {
    final seg = d.segment;
    final next = SegmentCursor(
      seg: seg.name,
      line: d.startLine + segmentLines(seg.text).length,
    );
    final current = streams[seg.stream];
    if (current == null || current.seg.compareTo(next.seg) <= 0) {
      streams[seg.stream] = next;
    }
  }
  return ExportCursor(streams);
}
