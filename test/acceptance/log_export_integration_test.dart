import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 导出链路的**跨层集成**测试（Dart 真文件 + 真实 gzip）。
///
/// 不叫“端到端”：它不经过 picker / 分享面板 / 上传通道，也不在真机上跑。
/// 层级划分见 `kb/projects/flclashtier/log-library-fix-plan-2026-12-12.md`。
String _line(String utc, String tag) => '${utc}Z [$tag] payload-$utc\n';

Future<void> _write(String path, String content) async {
  await File(path).parent.create(recursive: true);
  await File(path).writeAsString(content);
}

Future<String> _gunzip(File f) async {
  final bytes = await f.readAsBytes();
  return utf8.decode(gzip.decode(bytes));
}

ExportRequest _req({
  required String home,
  required ExportCursor cursor,
  required DateTime from,
  required DateTime to,
}) =>
    ExportRequest(
      homeDir: home,
      scopeName: 'zeroTier',
      bufferLogs: const [],
      aux: [ExportAux('aux.log', 'AUX', '2026-12-12 12:05:00 aux-line\n')],
      fromUtc: from,
      toUtc: to,
      offsetMin: 480,
      verbosity: 'detail',
      appVersion: '0.9.45+2026121201',
      packageName: 'com.flclashtier',
      platform: 'android 15',
      exportedAt: DateTime.utc(2026, 12, 12, 12, 30),
      cursor: cursor,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory home;
  late String live;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    home = await Directory.systemTemp.createTemp('export_it_');
    live = '${home.path}/logs/live';
    await _write('$live/zt-events-20261212-1.log',
        _line('2026-12-12 12:10:00', 'ZT') +
            _line('2026-12-12 12:20:00', 'ZT') +
            _line('2026-12-12 12:30:00', 'ZT'));
    await _write('$live/zt-diag-20261212-1.log',
        _line('2026-12-12 12:15:00', 'ZT-DIAG'));
  });

  tearDown(() async {
    await home.delete(recursive: true);
  });

  test('E1 首次导出：真实 gzip + header 字段 + 全部分卷 + 游标到位', () async {
    final result = await buildExport(_req(
      home: home.path,
      cursor: const ExportCursor(),
      from: DateTime.utc(2026, 12, 12, 12),
      to: DateTime.utc(2026, 12, 12, 13),
    ));
    expect(await result.file.exists(), isTrue);
    final text = await _gunzip(result.file);

    // header
    expect(text, contains('scope: zeroTier'));
    expect(text, contains('logVerbosity: detail'));
    expect(text, contains('exportSince: last-12h'));
    expect(text, contains('liveCount: 2'));
    expect(text, contains('tzOffset:'));
    expect(text, contains('auxCount: 1'));
    expect(text, contains('===== end of header ====='));
    // 正文：每个源的标记行都在
    expect(text, contains('payload-2026-12-12 12:10:00'));
    expect(text, contains('payload-2026-12-12 12:30:00'));
    expect(text, contains('payload-2026-12-12 12:15:00'));
    expect(text, contains('aux-line'));
    // 游标：两条流各推到自己末行
    expect(result.segments.length, 2);
    final advanced = advanceCursor(result.baseCursor, result.segments);
    expect(advanced.streams['zt-events']!.line, 3);
    expect(advanced.streams['zt-diag']!.line, 1);
  });

  test('E2 增量导出：不重不漏，exportSince 变 cursor', () async {
    final first = await buildExport(_req(
      home: home.path,
      cursor: const ExportCursor(),
      from: DateTime.utc(2026, 12, 12, 12),
      to: DateTime.utc(2026, 12, 12, 13),
    ));
    final cursor = advanceCursor(first.baseCursor, first.segments);

    // 追加两行（同一分卷）
    final f = File('$live/zt-events-20261212-1.log');
    await f.writeAsString(
      _line('2026-12-12 12:40:00', 'ZT') + _line('2026-12-12 12:50:00', 'ZT'),
      mode: FileMode.append,
    );

    final second = await buildExport(_req(
      home: home.path,
      cursor: cursor,
      from: DateTime.utc(2026, 12, 12, 12),
      to: DateTime.utc(2026, 12, 12, 13),
    ));
    final text = await _gunzip(second.file);
    expect(text, contains('exportSince: cursor'));
    expect(text, contains('cursorFrom: zt-events zt-events-20261212-1.log line=3'));
    // 不重复：已交付的行不再出现；不遗漏：新行都在
    expect(text, isNot(contains('payload-2026-12-12 12:10:00')));
    expect(text, isNot(contains('payload-2026-12-12 12:20:00')));
    expect(text, contains('payload-2026-12-12 12:40:00'));
    expect(text, contains('payload-2026-12-12 12:50:00'));
    // 没有新行的流不重新打包
    expect(text, isNot(contains('payload-2026-12-12 12:15:00')));

    final next = advanceCursor(second.baseCursor, second.segments);
    expect(next.streams['zt-events']!.line, 5);
    expect(next.streams['zt-diag']!.line, 1);
  });

  test('E3 按天导出：只含该本地日内容，不推游标，不动 live', () async {
    // 本地 12-13 的窗口 = UTC 12-12 16:00 → 12-13 16:00
    await _write('$live/zt-events-20261213-0.log',
        _line('2026-12-12 17:00:00', 'ZT-IN-DAY13'));
    await _write('$live/zt-events-20261212-1.log',
        _line('2026-12-12 10:00:00', 'ZT-OLD-DAY12'));

    await Preferences().setLogExportCursor(
      const ExportCursor({
        'zt-events': SegmentCursor(seg: 'zt-events-20261212-1.log', line: 9),
      }).encode(),
    );

    final file = await buildArchive(
      homeDir: home.path,
      localDay: DateTime.utc(2026, 12, 13),
      offsetMin: 480,
      verbosity: 'detail',
      appVersion: '0.9.45',
      packageName: 'com.flclashtier',
      platform: 'android 15',
      exportedAt: DateTime.utc(2026, 12, 13, 2),
    );
    expect(file, isNotNull);
    final text = await _gunzip(file!);
    expect(text, contains('scope: archive'));
    expect(text, contains('archiveDate: 2026-12-13'));
    expect(text, contains('ZT-IN-DAY13'));
    expect(text, isNot(contains('ZT-OLD-DAY12')));
    // 不推游标
    final cursorRaw = await Preferences().getLogExportCursor();
    expect(ExportCursor.decode(cursorRaw).streams['zt-events']!.line, 9);
    // 不删 live
    expect(await File('$live/zt-events-20261213-0.log').exists(), isTrue);
  });

  test('E4 构建失败：抛错且不产生游标副作用', () async {
    // 把 export 目录占成一个普通文件 → mkdir 必然失败
    await _write('${home.path}/logs/export', 'not a directory');
    await Preferences().setLogExportCursor(
      const ExportCursor({
        'zt-events': SegmentCursor(seg: 'zt-events-20261212-1.log', line: 2),
      }).encode(),
    );
    await expectLater(
      buildExport(_req(
        home: home.path,
        cursor: const ExportCursor(),
        from: DateTime.utc(2026, 12, 12, 12),
        to: DateTime.utc(2026, 12, 12, 13),
      )),
      throwsA(isA<FileSystemException>()),
    );
    final cursorRaw = await Preferences().getLogExportCursor();
    expect(ExportCursor.decode(cursorRaw).streams['zt-events']!.line, 2,
        reason: '失败绝不能动游标');
  });

  test('E5 跨层 fixture：D1–D7 真实记录经导出链路完整保留', () async {
    // 7 条真实格式样本（字段与 core/logpipe/FORMAT.md §6 一致）
    const d1 =
        '2026-12-12 12:10:01Z [ZT-DIAG] {"t":"2026-12-12T12:10:01.000Z","reason":"sendto-fail","d":1,"windowMs":1000,"fails":2,"missed":0,"byErrno":[{"errno":101,"name":"ENETUNREACH","n":2}],"top":[{"ep":"113.101.1.2:9993","fam":4,"errno":101,"n":2}],"endpointsOmitted":0}\n';
    const d2 =
        '2026-12-12 12:11:00Z [ZT-DIAG] {"t":"2026-12-12T12:11:00.000Z","reason":"peer-digest","d":2,"known":true,"peers":[{"addr":"a5cd13296e","paths":2,"pref":1,"rxS":200,"prefPath":{"addr":"113.101.1.2","port":9993,"fam":4,"rxS":200,"txS":3},"pathsOmitted":1}]}\n';
    const d3 =
        '2026-12-12 12:12:00Z [ZT-DIAG] {"t":"2026-12-12T12:12:00.000Z","reason":"periodic","metrics":{"frame_in":1,"frame_out":2,"ok_in":3,"nodeGen":1,"socketGen":2}}\n';
    const d4 =
        '2026-12-12 12:13:00Z [ZT-DIAG] {"t":"2026-12-12T12:13:00.000Z","reason":"peer-frames","d":4,"windowMs":10000,"peers":2,"tx":140,"rx":138,"top":[{"addr":"192.168.196.81","tx":120,"rx":118}],"peersOmitted":0,"dropped":0}\n';
    const d5 =
        '2026-12-12 12:14:00Z [ZT-DIAG] {"t":"2026-12-12T12:14:00.000Z","reason":"mihomo","d":5,"windowMs":300000,"conns":4,"newConns":2,"upTotal":1048576,"downTotal":8388608,"memMB":37,"dialErr":3,"dnsErr":1}\n';
    const d6 =
        '2026-12-12 12:16:00Z [APP] {"t":"2026-12-12T12:16:00.000+08:00","kind":"diag","zt":{"net":"wifi(validated)","bindFailures":0,"lastBindErr":null,"netSel":{"known":2,"notLosing":1,"validated":1,"list":[{"id":"100","transports":["wifi"],"iface":"wlan0","validated":true,"losing":false,"score":0,"chosen":true}]}}}\n';
    const d7 = '2026-12-12 12:17:00Z [SYS] battery=87 charging=true doze=0\n';
    await _write('$live/zt-diag-20261212-1.log', d1 + d2 + d3 + d4 + d5);
    await _write('$live/app-diag-20261212-1.log', d6);
    await _write('$live/zt-events-20261212-1.log', d7);

    final result = await buildExport(
      _req(
        home: home.path,
        cursor: const ExportCursor(),
        from: DateTime.utc(2026, 12, 12, 12),
        to: DateTime.utc(2026, 12, 12, 13),
      ),
    );
    final text = await _gunzip(result.file);

    for (final marker in <String>[
      '"d":1',
      '"reason":"sendto-fail"',
      '"d":2',
      'a5cd13296e',
      '"prefPath"',
      '"d":4',
      '"peer-frames"',
      '192.168.196.81',
      '"d":5',
      '"memMB":37',
      '"netSel"',
      '"chosen":true',
      '[SYS] battery=87',
    ]) {
      expect(text, contains(marker), reason: '跨层导出丢失 D 记录标记 $marker');
    }
    // 每条 diag JSON 行解压后仍是可解析的单行 JSON（没有被包装/转义）。
    var jsonDiag = 0;
    for (final line in text.split('\n')) {
      final i = line.indexOf('{');
      if (i < 0 ||
          (!line.contains('[ZT-DIAG]') && !line.contains('[APP]'))) {
        continue;
      }
      final payload = line.substring(i, line.lastIndexOf('}') + 1);
      final decoded = jsonDecode(payload);
      expect(decoded, isA<Map<String, dynamic>>());
      jsonDiag++;
    }
    expect(jsonDiag, 6, reason: 'D1–D6 六条 JSON 记录必须都可解析');
    final advanced = advanceCursor(result.baseCursor, result.segments);
    expect(advanced.streams['zt-diag']!.line, 5);
    expect(advanced.streams['app-diag']!.line, 1);
    expect(advanced.streams['zt-events']!.line, 1);
  });
}
