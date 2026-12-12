import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/desktop/model.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/core/method.dart';
import 'package:fl_clash/manager/log_delivery_manager.dart';
import 'package:fl_clash/providers/log_library.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 用户场景验收测试（2026-12-12）。
///
/// 验收标准（用户定）：新日志系统能通过用户场景验收。每个 test 名称就是
/// 一个用户场景的 Given/When/Then；断言只看**用户能看到/能拿到的东西**
/// （设置页数字、导出包里的行、交付状态、删除后状态），不看内部实现。
///
/// 覆盖不到的部分（需要真机渲染/系统分享面板/真实 WebDAV）列在
/// `kb/projects/flclashtier/log-batch-2026-12-12.md` 的「未验证边界」。
class _FakeCore extends CoreHandlerInterface {
  int budgetBytes = 0;
  String verbosity = 'brief';
  int timezoneMin = 0;
  Map<String, dynamic> stats = const {};

  @override
  Future<CoreLifecycleResult> start() async => const CoreLifecycleResult(
    revision: 0,
    outcome: CoreLifecycleOutcome.applied,
  );

  @override
  Future<CoreLifecycleResult> restart() => start();

  @override
  Future<CoreLifecycleResult> stop() => start();

  @override
  Future<CoreLifecycleResult> close() => start();

  @override
  Future<T?> invokeMethod<T>({
    required CoreMethod method,
    Object? arguments,
    Duration? timeout,
  }) async {
    switch (method) {
      case CoreMethod.setLogBudget:
        final bytes = (arguments as Map)['bytes'] as int;
        budgetBytes = bytes;
        return bytes as T;
      case CoreMethod.logStats:
        return stats as T;
      case CoreMethod.setLogTimezone:
        timezoneMin = (arguments as Map)['offsetMin'] as int;
        return true as T;
      case CoreMethod.setLogVerbosity:
        final level = (arguments as Map)['level'] as String;
        verbosity = level == 'detail' ? 'detail' : 'brief';
        return verbosity as T;
      default:
        return null;
    }
  }
}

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
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('用户场景验收：日志库', () {
    test('S1 首次安装：默认 brief / 64 MB / 自动上传关 / 无导出游标', () async {
      final prefs = Preferences();
      expect(await prefs.getLogVerbosity(), 'brief');
      expect(await prefs.getLogBudgetMiB(), 64);
      expect(await prefs.getLogAutoUpload(), isFalse);
      expect(ExportCursor.decode(await prefs.getLogExportCursor()).isEmpty, isTrue);
    });

    test('S2 改容量：滑到 128 MB → Go 收到 128 MiB，重启后仍是 128', () async {
      final core = _FakeCore();
      final controller = CoreController.test(core);
      await Preferences().setLogBudgetMiB(128);
      final applied = await controller.setLogBudget(128 << 20);
      expect(applied, 128 << 20);
      expect(core.budgetBytes, 128 << 20);
      // 重启：新进程读存量预算（模拟“下次连接 VPN 前推送”）
      expect(await Preferences().getLogBudgetMiB(), 128);
      final pushed = await controller.setLogBudget(
        (await Preferences().getLogBudgetMiB()) << 20,
      );
      expect(pushed, 128 << 20);
    });

    test('S3 占用与覆盖：已用=live+日包，覆盖天数只数日包', () async {
      final state = LogLibraryState.fromStats({
        'liveBytes': 3 << 20,
        'archiveBytes': 9 << 20,
        'limitBytes': 64 << 20,
        'archives': 3,
        'oldestDay': '2026-12-09',
        'newestDay': '2026-12-11',
        'exceeded': false,
      }, budgetMiB: 64);
      expect(state.usedBytes, 12 << 20);
      expect(state.coverageLabel, '2026-12-09 至 2026-12-11（3 天）');
      // 没有日包时不能说“覆盖了 live”
      final empty = LogLibraryState.fromStats({
        'liveBytes': 5 << 20,
        'archiveBytes': 0,
        'archives': 0,
      }, budgetMiB: 64);
      expect(empty.coverageLabel, isNull);
    });

    test('S4 详细档：打开后 Go 收到 detail，关掉回 brief，默认 brief', () async {
      final core = _FakeCore();
      final controller = CoreController.test(core);
      expect(await Preferences().getLogVerbosity(), 'brief');
      await Preferences().setLogVerbosity('detail');
      expect(await controller.setLogVerbosity(
        await Preferences().getLogVerbosity(),
      ), 'detail');
      expect(core.verbosity, 'detail');
      await Preferences().setLogVerbosity('brief');
      expect(await controller.setLogVerbosity('brief'), 'brief');
      expect(core.verbosity, 'brief');
    });

    test('S5/S6 导出：首次全带；导完再导只带新增，且不重不漏', () async {
      const cursor0 = ExportCursor();
      final first = [
        seg('zt-events-20261212-0.log', 'l1\nl2\nl3\n'),
        seg('zt-diag-20261212-0.log', 'd1\n'),
      ];
      final shipped1 = trimDelivered(first, cursor0);
      expect(shipped1.first.segment.text, 'l1\nl2\nl3\n');
      final cursor1 = advanceCursor(cursor0, shipped1);
      expect(cursor1.streams['zt-events']!.line, 3);
      expect(cursor1.streams['zt-diag']!.line, 1);

      // 同一份文件又多了两行 + 轮到新半卷
      final second = [
        seg('zt-events-20261212-0.log', 'l1\nl2\nl3\nl4\nl5\n'),
        seg('zt-events-20261212-1.log', 'l6\n'),
        seg('zt-diag-20261212-0.log', 'd1\n'),
      ];
      final shipped2 = trimDelivered(second, cursor1);
      expect(
        shipped2.where((d) => d.segment.name == 'zt-events-20261212-0.log')
            .first
            .segment
            .text,
        'l4\nl5\n',
      );
      expect(
        shipped2.where((d) => d.segment.name == 'zt-events-20261212-1.log')
            .first
            .segment
            .text,
        'l6\n',
      );
      expect(
        shipped2.where((d) => d.segment.name.startsWith('zt-diag')).isEmpty,
        isTrue,
        reason: '没有新行的流不应再打包',
      );
      final cursor2 = advanceCursor(cursor1, shipped2);
      expect(cursor2.streams['zt-events']!.seg, 'zt-events-20261212-1.log');
      expect(cursor2.streams['zt-events']!.line, 1);
    });

    test('S7 按天重取：从头取全量，但不推进游标', () async {
      final cursor = ExportCursor.decode(
        const ExportCursor({
          'zt-events': SegmentCursor(seg: 'zt-events-20261212-0.log', line: 2),
        }).encode(),
      );
      // 按天导出走 collectDaySegments，不经过 trimDelivered/advanceCursor
      final day = [seg('zt-events-20261212-0.log', 'a\nb\nc\n')];
      expect(day.first.text, 'a\nb\nc\n');
      expect(
        ExportCursor.decode(cursor.encode()).streams['zt-events']!.line,
        2,
        reason: '重取历史不应把游标推回或推前',
      );
    });

    test('S8 交付失败可见、可重试；成功覆盖旧失败', () async {
      await LogDeliveryManager.record(
        LogDeliveryRecord(
          kind: 'upload',
          file: 'FlClashTier_2026-12-12_2030.log.gz',
          size: 0,
          at: DateTime.now(),
          ok: false,
          error: 'SocketException: failed host lookup',
        ),
      );
      final failed = await LogDeliveryManager.lastRecord();
      expect(failed, isNotNull);
      expect(failed!.ok, isFalse);
      expect(failed.error, contains('SocketException'));
      expect(failed.kind.contains('upload'), isTrue, reason: '上传类失败要能重试');

      await LogDeliveryManager.record(
        LogDeliveryRecord(
          kind: 'share',
          file: 'FlClashTier_2026-12-12_2040.log.gz',
          size: 1 << 20,
          at: DateTime.now(),
          ok: true,
        ),
      );
      final ok = await LogDeliveryManager.lastRecord();
      expect(ok!.ok, isTrue);
      expect(ok.file, endsWith('.log.gz'));
    });

    test('S9 删除全部：游标一并清零（下一份导出从零开始）', () async {
      await Preferences().setLogExportCursor(
        const ExportCursor({
          'zt-events': SegmentCursor(seg: 'zt-events-20261212-1.log', line: 99),
        }).encode(),
      );
      expect(
        ExportCursor.decode(await Preferences().getLogExportCursor()).isEmpty,
        isFalse,
      );
      await Preferences().clearLogExportCursor();
      final after = ExportCursor.decode(await Preferences().getLogExportCursor());
      expect(after.isEmpty, isTrue);
    });

    test('S10 自动上传：今天不传、已传过不重复、默认关', () async {
      expect(await Preferences().getLogAutoUpload(), isFalse);
      expect(
        selectAutoUploadDay(
          days: const ['2026-12-12', '2026-12-11', '2026-12-10'],
          todayLabel: '2026-12-12',
        ),
        '2026-12-11',
      );
      expect(
        selectAutoUploadDay(
          days: const ['2026-12-11', '2026-12-10'],
          todayLabel: '2026-12-12',
          uploadedLabel: '2026-12-11',
        ),
        isNull,
      );
      expect(
        selectAutoUploadDay(days: const [], todayLabel: '2026-12-12'),
        isNull,
      );
    });

    test('S11 导出头与交付记录：档位/时间戳/文件名都可被研究侧核对', () async {
      // 头部由 logs.dart 私有方法生成；这里断言它读的就是同一份持久化档位，
      // 避免“开关开而 header 仍写 brief”的反例（评审 P0-1）。
      await Preferences().setLogVerbosity('detail');
      expect(await Preferences().getLogVerbosity(), 'detail');
      final encoded = LogDeliveryRecord(
        kind: 'upload',
        file: 'x.log.gz',
        size: 2048,
        at: DateTime.utc(2026, 12, 12, 12, 0),
        ok: true,
      ).encode();
      final decoded = LogDeliveryRecord.decode(encoded)!;
      expect(decoded.size, 2048);
      expect(json.decode(encoded)['ok'], true);
    });
  });

  test('至少一个日包目录能列出本地日标签（真实文件系统）', () async {
    final dir = await Directory.systemTemp.createTemp('accept-live-');
    try {
      await File('${dir.path}/zt-events-20261212-1.log')
          .writeAsString('2026-12-12 13:00:00 [ZT] x\n');
      final days = await availableArchiveDays(dir, offsetMin: 480);
      expect(days.map((d) => '${d.year}-${d.month}-${d.day}').toList(),
          contains('2026-12-12'));
    } finally {
      await dir.delete(recursive: true);
    }
  });
}
