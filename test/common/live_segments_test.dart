import 'dart:io';

import 'package:fl_clash/common/live_segments.dart';
import 'package:flutter_test/flutter_test.dart';

/// 行首时间戳是 UTC —— 构造样本时必须写 UTC 真值，不能按文件名猜。
String line(String utc) => '${utc}Z [ZT] x | q=1\n';

LiveSegment seg(String name, String utcFirst, [String? utcLast]) =>
    LiveSegment.parseName(
      name,
      text: line(utcFirst) + (utcLast == null ? '' : line(utcLast)),
    )!;

void main() {
  group('parseName（文件名只是标签）', () {
    test('splits stream / day / half', () {
      final s = LiveSegment.parseName('zt-events-20261208-1.log');
      expect(s, isNotNull);
      expect(s!.stream, 'zt-events');
      expect(s.half, 1);
      expect(s.dayUtc, DateTime.utc(2026, 12, 8));
    });

    test('ignores rotated .1 history and unrelated names', () {
      expect(LiveSegment.parseName('zt-events-20261208-0.log.1'), isNull);
      expect(LiveSegment.parseName('zt-events.log'), isNull);
      expect(LiveSegment.parseName('FlClashTier_2026-12-08_1920.log'), isNull);
      expect(LiveSegment.parseName('app-diag-20261308-0.log'), isNull); // 13 月
    });
  });

  group('intersects 只看正文时间戳（P0 反例）', () {
    test('+08 时区：本地 02:00 的“最近 12h”必须包含当前活动分卷', () {
      // 真实场景：本地 12-13 02:00 = UTC 12-12 18:00。
      // Go 按本地墙钟命名 → zt-events-20261213-0.log；
      // 正文首行是它真实开始写入的时刻（UTC 16:00 左右）。
      final active = seg(
        'zt-events-20261213-0.log',
        '2026-12-12 16:05:00',
        '2026-12-12 17:59:58',
      );
      final to = DateTime.utc(2026, 12, 12, 18);
      final from = to.subtract(const Duration(hours: 12)); // 06:00 UTC
      expect(
        intersects(active, from, to),
        isTrue,
        reason: '旧实现按“文件名=UTC 日 12-13 → 00:00 才开始”判定而整卷漏掉，这就是审计 P0-1',
      );
    });

    test('+08 时区：本地日导出不能把前一天的分卷整卷带进来', () {
      // 本地 12-13 的窗口 = UTC 12-12 16:00 → 12-13 16:00。
      // 名为 …20261212-1 的卷实际只覆盖到 UTC 12-12 10:00，与本地 12-13 无交集。
      final prevHalf = seg(
        'zt-events-20261212-1.log',
        '2026-12-12 04:00:00',
        '2026-12-12 10:00:00',
      );
      final (from, to) = utcWindowOfLocalDay(
        DateTime.utc(2026, 12, 13),
        8 * 60,
      );
      expect(intersects(prevHalf, from, to), isFalse);
    });

    test('+08 时区：本地 23:50 / 00:10 / 12:10 三个边界', () {
      // 本地 23:50 = UTC 15:50（仍属本地当天第二半）
      final late = seg('zt-events-20261212-1.log', '2026-12-12 15:50:00');
      // 本地 00:10 = UTC 16:10（已属次日第一半）
      final early = seg('zt-events-20261213-0.log', '2026-12-12 16:10:00');
      // 本地 12:10 = UTC 04:10（属当天第二半）
      final noon = seg('zt-events-20261213-1.log', '2026-12-13 04:10:00');

      // 本地 12-12 的窗口 = UTC 12-11 16:00 → 12-12 16:00
      final (f12, t12) = utcWindowOfLocalDay(DateTime.utc(2026, 12, 12), 480);
      expect(intersects(late, f12, t12), isTrue);
      expect(intersects(early, f12, t12), isFalse);

      // 本地 12-13 的窗口 = UTC 12-12 16:00 → 12-13 16:00
      final (f13, t13) = utcWindowOfLocalDay(DateTime.utc(2026, 12, 13), 480);
      expect(intersects(early, f13, t13), isTrue);
      expect(intersects(noon, f13, t13), isTrue);
      expect(intersects(late, f13, t13), isFalse);
    });

    test('−05 时区：窗口换算同样成立', () {
      // 本地 12-12 20:00（−5）= UTC 12-13 01:00
      final s = seg('zt-events-20261212-1.log', '2026-12-13 01:00:00');
      final (from, to) = utcWindowOfLocalDay(
        DateTime.utc(2026, 12, 12),
        -5 * 60,
      );
      expect(intersects(s, from, to), isTrue);
      // UTC 12-14 01:00 = 本地 12-13 20:00，不属于本地 12-12
      final next = seg('zt-events-20261213-1.log', '2026-12-14 01:00:00');
      expect(intersects(next, from, to), isFalse);
    });

    test('空卷/无时间戳的卷不参与窗口（不冒充“覆盖了 12 小时”）', () {
      final empty = LiveSegment.parseName('zt-events-20261208-0.log')!;
      expect(empty.coveredUtc, isNull);
      final to = DateTime.utc(2026, 12, 9, 0);
      expect(
        intersects(empty, to.subtract(const Duration(hours: 12)), to),
        isFalse,
      );
    });

    test('时间非单调（时钟回拨）：覆盖区间取 min..max', () {
      final s = LiveSegment.parseName(
        'zt-events-20261208-1.log',
        text:
            '2026-12-08 12:00:00Z [ZT] a\n'
            '2026-12-08 09:00:00Z [ZT] b\n'
            '2026-12-08 11:00:00Z [ZT] c\n',
      )!;
      final covered = s.coveredUtc!;
      expect(covered.$1, DateTime.utc(2026, 12, 8, 9));
      expect(covered.$2, DateTime.utc(2026, 12, 8, 12));
      // 用 first/last 会得出 12:00..11:00 的错误区间；10:10 的窗口就会漏。
      expect(
        intersects(
          s,
          DateTime.utc(2026, 12, 8, 10, 10),
          DateTime.utc(2026, 12, 8, 10, 20),
        ),
        isTrue,
      );
    });

    test('非空但无可信时间戳 → 保守纳入并标记 unverified', () {
      final broken = LiveSegment.parseName(
        'zt-diag-20261208-1.log',
        text: 'garbage without timestamp\n',
      )!;
      expect(broken.coveredUtc, isNull);
      expect(broken.unverified, isTrue);
      final to = DateTime.utc(2026, 12, 9, 0);
      expect(
        intersects(broken, to.subtract(const Duration(hours: 12)), to),
        isTrue,
        reason: '宁可多带，不静默漏证据',
      );
      // 空文件才是真的没内容
      final empty = LiveSegment.parseName('zt-diag-20261208-0.log')!;
      expect(empty.unverified, isFalse);
      expect(
        intersects(empty, to.subtract(const Duration(hours: 12)), to),
        isFalse,
      );
    });

    test('窗口内只取真正相交的那一卷', () {
      // 分段覆盖 = 首行到末行（单行卷只覆盖那一瞬），所以让 a 真的跨到 02:00 之后。
      final a = seg(
        'zt-events-20261208-0.log',
        '2026-12-08 01:00:00',
        '2026-12-08 03:00:00',
      );
      final b = seg('zt-events-20261208-1.log', '2026-12-08 13:00:00');
      final from = DateTime.utc(2026, 12, 8, 2);
      final to = DateTime.utc(2026, 12, 8, 6);
      expect(intersects(a, from, to), isTrue);
      expect(intersects(b, from, to), isFalse);
    });
  });

  group('collectLiveSegments', () {
    test('reads only segments whose content intersects the window', () async {
      final dir = await Directory.systemTemp.createTemp('live_seg');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/zt-events-20261208-0.log')
          .writeAsString(line('2026-12-08 01:00:00'));
      await File('${dir.path}/zt-events-20261208-1.log')
          .writeAsString(line('2026-12-08 13:00:00'));
      await File('${dir.path}/zt-events-20261208-0.log.1')
          .writeAsString('ignored\n');

      final segs = await collectLiveSegments(
        dir,
        fromUtc: DateTime.utc(2026, 12, 8, 12),
        toUtc: DateTime.utc(2026, 12, 8, 20),
        passDelay: Duration.zero,
      );
      expect(segs.map((s) => s.name), ['zt-events-20261208-1.log']);
    });

    test('second pass catches a segment created during rotation', () async {
      final dir = await Directory.systemTemp.createTemp('live_rot');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/zt-events-20261208-0.log')
          .writeAsString(line('2026-12-08 11:59:59'));

      final segs = await collectLiveSegments(
        dir,
        fromUtc: DateTime.utc(2026, 12, 8, 0),
        toUtc: DateTime.utc(2026, 12, 8, 13),
        onPass: (pass) async {
          expect(pass, 0);
          await File('${dir.path}/zt-events-20261208-1.log')
              .writeAsString(line('2026-12-08 12:00:01'));
        },
      );
      expect(segs.map((s) => s.name), [
        'zt-events-20261208-0.log',
        'zt-events-20261208-1.log',
      ], reason: '换卷那一刻出现的新半卷必须被同一批读取包含');
    });

    test('空文件不算覆盖，不进入导出', () async {
      final dir = await Directory.systemTemp.createTemp('live_empty');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/zt-events-20261208-0.log').writeAsString('');
      final segs = await collectLiveSegments(
        dir,
        fromUtc: DateTime.utc(2026, 12, 8, 0),
        toUtc: DateTime.utc(2026, 12, 9, 0),
        passDelay: Duration.zero,
      );
      expect(segs, isEmpty);
    });

    test('range reports first and last timestamps', () {
      final s = LiveSegment.parseName(
        'zt-events-20261208-0.log',
        text:
            '2026-12-08 01:00:00Z [ZT] a\n2026-12-08 02:00:00Z [ZT] b\n',
      )!;
      expect(s.range, ('2026-12-08 01:00:00', '2026-12-08 02:00:00'));
      expect(s.coveredUtc, (
        DateTime.utc(2026, 12, 8, 1),
        DateTime.utc(2026, 12, 8, 2),
      ));
    });
  });

  group('archive day helpers', () {
    test('collectDaySegments returns both halves of that local day only', () async {
      final dir = await Directory.systemTemp.createTemp('live_day');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/zt-events-20261207-1.log')
          .writeAsString(line('2026-12-07 13:00:00'));
      await File('${dir.path}/zt-events-20261208-0.log')
          .writeAsString(line('2026-12-08 01:00:00'));
      await File('${dir.path}/zt-events-20261208-1.log')
          .writeAsString(line('2026-12-08 13:00:00'));

      final segs = await collectDaySegments(dir, DateTime.utc(2026, 12, 8));
      expect(segs.map((s) => s.name), [
        'zt-events-20261208-0.log',
        'zt-events-20261208-1.log',
      ]);
    });

    test('+08：本地日按窗口取，与文件名无关', () async {
      final dir = await Directory.systemTemp.createTemp('live_day_tz');
      addTearDown(() => dir.delete(recursive: true));
      // 本地 12-13 00:05 = UTC 12-12 16:05，文件名却是 12-13
      await File('${dir.path}/zt-events-20261213-0.log')
          .writeAsString(line('2026-12-12 16:05:00'));
      // 本地 12-12 23:00 = UTC 12-12 15:00，文件名是 12-12 第二半
      await File('${dir.path}/zt-events-20261212-1.log')
          .writeAsString(line('2026-12-12 15:00:00'));

      final day13 = await collectDaySegments(
        dir,
        DateTime.utc(2026, 12, 13),
        offsetMin: 480,
      );
      expect(day13.map((s) => s.name), ['zt-events-20261213-0.log']);
      final day12 = await collectDaySegments(
        dir,
        DateTime.utc(2026, 12, 12),
        offsetMin: 480,
      );
      expect(day12.map((s) => s.name), ['zt-events-20261212-1.log']);
    });

    test('availableArchiveDays uses content, newest first', () async {
      final dir = await Directory.systemTemp.createTemp('live_days');
      addTearDown(() => dir.delete(recursive: true));
      for (final d in ['20261206', '20261208', '20261207']) {
        await File('${dir.path}/zt-events-$d-0.log')
            .writeAsString(line('${d.substring(0, 4)}-${d.substring(4, 6)}-${d.substring(6, 8)} 01:00:00'));
      }
      // 无时间戳的杂物文件不产生日期
      await File('${dir.path}/zt-events-20261209-0.log').writeAsString('x\n');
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

    test('archive-only days still selectable after live pruning', () async {
      final live = await Directory.systemTemp.createTemp('live_only');
      final arch = await Directory.systemTemp.createTemp('arch_only');
      addTearDown(() => live.delete(recursive: true));
      addTearDown(() => arch.delete(recursive: true));

      await File('${live.path}/zt-events-20261209-0.log')
          .writeAsString(line('2026-12-09 01:00:00'));
      await File('${arch.path}/2026-12-07.log.gz').writeAsString('x');

      final days = await availableArchiveDays(live, archiveDir: arch);
      expect(days, [DateTime.utc(2026, 12, 9), DateTime.utc(2026, 12, 7)]);
    });

    test('same day in both stores appears once', () async {
      final live = await Directory.systemTemp.createTemp('live_dup');
      final arch = await Directory.systemTemp.createTemp('arch_dup');
      addTearDown(() => live.delete(recursive: true));
      addTearDown(() => arch.delete(recursive: true));

      await File('${live.path}/zt-events-20261208-1.log')
          .writeAsString(line('2026-12-08 13:00:00'));
      await File('${arch.path}/2026-12-08.log.gz').writeAsString('x');

      final days = await availableArchiveDays(live, archiveDir: arch);
      expect(days, [DateTime.utc(2026, 12, 8)]);
    });
  });
}
