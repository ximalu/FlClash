import 'package:fl_clash/common/log_cursor.dart';
import 'package:fl_clash/common/live_segments.dart';
import 'package:flutter_test/flutter_test.dart';

LiveSegment seg(String name, String text) {
  final m = RegExp(r'^(.+)-(\d{8})-([01])\.log$').firstMatch(name)!;
  final d = m.group(2)!;
  return LiveSegment(
    name: name,
    stream: m.group(1)!,
    dayUtc: DateTime.utc(
      int.parse(d.substring(0, 4)),
      int.parse(d.substring(4, 6)),
      int.parse(d.substring(6, 8)),
    ),
    half: int.parse(m.group(3)!),
    text: text,
  );
}

void main() {
  group('trimDelivered', () {
    test('没有游标时整卷都要（首次导出）', () {
      final segs = [seg('zt-events-20261212-0.log', 'a\nb\n')];
      final out = trimDelivered(segs, const ExportCursor());
      expect(out.length, 1);
      expect(out.first.segment.text, 'a\nb\n');
      expect(out.first.startLine, 0);
    });

    test('游标在卷中：只留后面的行，且 startLine 正确', () {
      final segs = [seg('zt-events-20261212-0.log', 'a\nb\nc\n')];
      const cursor = ExportCursor({
        'zt-events': SegmentCursor(seg: 'zt-events-20261212-0.log', line: 2),
      });
      final out = trimDelivered(segs, cursor);
      expect(out.length, 1);
      expect(out.first.segment.text, 'c\n');
      expect(out.first.startLine, 2);
    });

    test('比游标更旧的分卷整卷跳过', () {
      final segs = [
        seg('zt-events-20261212-0.log', 'old\n'),
        seg('zt-events-20261212-1.log', 'new\n'),
      ];
      const cursor = ExportCursor({
        'zt-events': SegmentCursor(seg: 'zt-events-20261212-1.log', line: 0),
      });
      final out = trimDelivered(segs, cursor);
      expect(out.map((e) => e.segment.name).toList(), [
        'zt-events-20261212-1.log',
      ]);
    });

    test('游标已到末尾：本卷不再输出（不空转）', () {
      final segs = [seg('zt-events-20261212-0.log', 'a\nb\n')];
      const cursor = ExportCursor({
        'zt-events': SegmentCursor(seg: 'zt-events-20261212-0.log', line: 2),
      });
      expect(trimDelivered(segs, cursor), isEmpty);
    });

    test('没写完的行不算已交付', () {
      final segs = [seg('zt-events-20261212-0.log', 'a\nb\nc')];
      const cursor = ExportCursor({
        'zt-events': SegmentCursor(seg: 'zt-events-20261212-0.log', line: 2),
      });
      final out = trimDelivered(segs, cursor);
      expect(out.first.segment.text, 'c'); // 保持无尾换行，不伪造行结束
    });
  });

  group('advanceCursor', () {
    test('推进到绝对行号（startLine + 交付行数）', () {
      final segs = [seg('zt-events-20261212-0.log', 'a\nb\nc\n')];
      const cursor = ExportCursor({
        'zt-events': SegmentCursor(seg: 'zt-events-20261212-0.log', line: 2),
      });
      final delivered = trimDelivered(segs, cursor);
      final next = advanceCursor(cursor, delivered);
      expect(next.streams['zt-events']!.line, 3);
      expect(next.streams['zt-events']!.seg, 'zt-events-20261212-0.log');
    });

    test('不会把游标退回旧卷（输入乱序）', () {
      final older = seg('zt-events-20261212-0.log', 'x\n');
      final newer = seg('zt-events-20261212-1.log', 'y\n');
      const cursor = ExportCursor({
        'zt-events': SegmentCursor(seg: 'zt-events-20261212-1.log', line: 1),
      });
      final next = advanceCursor(cursor, [
        DeliveredSegment(segment: older, startLine: 0, endedWithNewline: true),
        DeliveredSegment(segment: newer, startLine: 0, endedWithNewline: true),
      ]);
      expect(next.streams['zt-events']!.seg, 'zt-events-20261212-1.log');
      expect(next.streams['zt-events']!.line, 1);
    });

    test('多流各推各的', () {
      final a = seg('zt-events-20261212-0.log', 'a\n');
      final b = seg('zt-diag-20261212-0.log', 'b1\nb2\n');
      final next = advanceCursor(const ExportCursor(), [
        DeliveredSegment(segment: a, startLine: 0, endedWithNewline: true),
        DeliveredSegment(segment: b, startLine: 0, endedWithNewline: true),
      ]);
      expect(next.streams['zt-events']!.line, 1);
      expect(next.streams['zt-diag']!.line, 2);
    });
  });

  group('decode/encode', () {
    test('往返保持', () {
      const cursor = ExportCursor({
        'zt-events': SegmentCursor(seg: 'zt-events-20261212-1.log', line: 7),
      });
      final back = ExportCursor.decode(cursor.encode());
      expect(back.streams['zt-events']!.line, 7);
      expect(back.streams['zt-events']!.seg, 'zt-events-20261212-1.log');
    });

    test('坏数据当作没有游标（宁重复不漏行）', () {
      expect(ExportCursor.decode('not json').isEmpty, isTrue);
      expect(ExportCursor.decode(null).isEmpty, isTrue);
      expect(ExportCursor.decode('{"zt-events":{"line":-1}}').isEmpty, isTrue);
    });
  });
}
