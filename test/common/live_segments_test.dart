import 'dart:io';

import 'package:fl_clash/common/live_segments.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseName', () {
    test('splits stream / day / half', () {
      final s = LiveSegment.parseName('zt-events-20261208-1.log');
      expect(s, isNotNull);
      expect(s!.stream, 'zt-events');
      expect(s.half, 1);
      expect(s.dayUtc, DateTime.utc(2026, 12, 8));
      expect(s.startUtc, DateTime.utc(2026, 12, 8, 12));
      expect(s.endUtc, DateTime.utc(2026, 12, 9, 0));
    });

    test('ignores rotated .1 history and unrelated names', () {
      expect(LiveSegment.parseName('zt-events-20261208-0.log.1'), isNull);
      expect(LiveSegment.parseName('zt-events.log'), isNull);
      expect(LiveSegment.parseName('FlClashTier_2026-12-08_1920.log'), isNull);
      expect(LiveSegment.parseName('app-diag-20261308-0.log'), isNull); // 13 月
    });
  });

  group('intersects', () {
    final s0 = LiveSegment.parseName('zt-events-20261208-0.log')!;
    final s1 = LiveSegment.parseName('zt-events-20261208-1.log')!;

    test('window crossing midnight includes both adjacent halves', () {
      final s8_1 = LiveSegment.parseName('zt-events-20261208-1.log')!;
      final s9_0 = LiveSegment.parseName('zt-events-20261209-0.log')!;
      final to = DateTime.utc(2026, 12, 9, 8);
      final from = to.subtract(const Duration(hours: 12)); // 12-08 20:00
      expect(intersects(s8_1, from, to), isTrue); // 20:00–24:00
      expect(intersects(s9_0, from, to), isTrue); // 00:00–08:00
      expect(intersects(s0, from, to), isFalse); // 12-08 00:00–12:00 已在窗外
    });

    test('window inside one half picks only that half', () {
      final from = DateTime.utc(2026, 12, 8, 2);
      final to = DateTime.utc(2026, 12, 8, 6);
      expect(intersects(s0, from, to), isTrue);
      expect(intersects(s1, from, to), isFalse);
    });
  });

  group('collectLiveSegments', () {
    test('reads only segments intersecting the window', () async {
      final dir = await Directory.systemTemp.createTemp('live_seg');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/zt-events-20261208-0.log')
          .writeAsString('2026-12-08 01:00:00 [ZT] a\n');
      await File('${dir.path}/zt-events-20261208-1.log')
          .writeAsString('2026-12-08 13:00:00 [ZT] b\n');
      await File('${dir.path}/zt-events-20261208-0.log.1')
          .writeAsString('ignored\n');

      final segs = await collectLiveSegments(
        dir,
        fromUtc: DateTime.utc(2026, 12, 8, 8),
        toUtc: DateTime.utc(2026, 12, 8, 20),
        passDelay: Duration.zero,
      );
      // 08:00–20:00 同时命中半卷 0（08:00–12:00）与半卷 1（12:00–20:00）；
      // .1 历史档不是当日分卷，必须排除。
      expect(segs.map((s) => s.name), [
        'zt-events-20261208-0.log',
        'zt-events-20261208-1.log',
      ]);
    });

    test('second pass catches a segment created during rotation', () async {
      final dir = await Directory.systemTemp.createTemp('live_rot');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/zt-events-20261208-0.log')
          .writeAsString('2026-12-08 11:59:59 [ZT] a\n');

      // onPass(0) 在第一遍读完、第二遍列目录之前执行 —— 这正是 12:00 换卷的时刻。
      final segs = await collectLiveSegments(
        dir,
        fromUtc: DateTime.utc(2026, 12, 8, 0),
        toUtc: DateTime.utc(2026, 12, 8, 13),
        onPass: (pass) async {
          expect(pass, 0);
          await File('${dir.path}/zt-events-20261208-1.log')
              .writeAsString('2026-12-08 12:00:01 [ZT] b\n');
        },
      );
      expect(
        segs.map((s) => s.name),
        ['zt-events-20261208-0.log', 'zt-events-20261208-1.log'],
        reason: '换卷那一刻出现的新半卷必须被同一批读取包含',
      );
    });

    test('range reports first and last timestamps', () {
      final s = LiveSegment.parseName(
        'zt-events-20261208-0.log',
        text: '2026-12-08 01:00:00 [ZT] a\n2026-12-08 02:00:00 [ZT] b\n',
      )!;
      expect(s.range, ('2026-12-08 01:00:00', '2026-12-08 02:00:00'));
    });
  });

  group('archive day helpers', () {
    test('collectDaySegments returns both halves of that day only', () async {
      final dir = await Directory.systemTemp.createTemp('live_day');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/zt-events-20261207-1.log')
          .writeAsString('2026-12-07 13:00:00 [ZT] prev\n');
      await File('${dir.path}/zt-events-20261208-0.log')
          .writeAsString('2026-12-08 01:00:00 [ZT] a\n');
      await File('${dir.path}/zt-events-20261208-1.log')
          .writeAsString('2026-12-08 13:00:00 [ZT] b\n');

      final segs = await collectDaySegments(dir, DateTime.utc(2026, 12, 8));
      expect(segs.map((s) => s.name), [
        'zt-events-20261208-0.log',
        'zt-events-20261208-1.log',
      ]);
    });

    test('availableArchiveDays is newest first and skips stray files', () async {
      final dir = await Directory.systemTemp.createTemp('live_days');
      addTearDown(() => dir.delete(recursive: true));
      for (final d in ['20261206', '20261208', '20261207']) {
        await File('${dir.path}/zt-events-$d-0.log').writeAsString('x\n');
      }
      await File('${dir.path}/zt-events.log').writeAsString('x\n');
      await File('${dir.path}/notes.txt').writeAsString('x\n');

      final days = await availableArchiveDays(dir);
      expect(days, [
        DateTime.utc(2026, 12, 8),
        DateTime.utc(2026, 12, 7),
        DateTime.utc(2026, 12, 6),
      ]);
    });

    test('availableArchiveDays on a missing dir returns empty', () async {
      final days = await availableArchiveDays(
        Directory('/nonexistent/flclash/live'),
      );
      expect(days, isEmpty);
    });

    test('archiveDayOf parses nightly package names only', () {
      expect(archiveDayOf('2026-12-07.log.gz'), DateTime.utc(2026, 12, 7));
      expect(archiveDayOf('2026-13-01.log.gz'), isNull);
      expect(archiveDayOf('zt-events-20261207-0.log'), isNull);
      expect(archiveDayOf('2026-12-07.log'), isNull);
    });

    // 关键回归：live 已被清掉、只剩日包的那天，必须依然可选。
    test('archive-only days still selectable after live pruning', () async {
      final live = await Directory.systemTemp.createTemp('live_only');
      final arch = await Directory.systemTemp.createTemp('arch_only');
      addTearDown(() => live.delete(recursive: true));
      addTearDown(() => arch.delete(recursive: true));

      await File('${live.path}/zt-events-20261209-0.log')
          .writeAsString('2026-12-09 01:00:00 [ZT] a\n');
      await File('${arch.path}/2026-12-07.log.gz').writeAsString('x');

      final days = await availableArchiveDays(live, archiveDir: arch);
      expect(days, [
        DateTime.utc(2026, 12, 9),
        DateTime.utc(2026, 12, 7),
      ]);
    });

    test('same day in both stores appears once', () async {
      final live = await Directory.systemTemp.createTemp('live_dup');
      final arch = await Directory.systemTemp.createTemp('arch_dup');
      addTearDown(() => live.delete(recursive: true));
      addTearDown(() => arch.delete(recursive: true));

      await File('${live.path}/zt-events-20261208-1.log')
          .writeAsString('2026-12-08 13:00:00 [ZT] a\n');
      await File('${arch.path}/2026-12-08.log.gz').writeAsString('x');

      final days = await availableArchiveDays(live, archiveDir: arch);
      expect(days, [DateTime.utc(2026, 12, 8)]);
    });
  });
}
