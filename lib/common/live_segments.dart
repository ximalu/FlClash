import 'dart:async';
import 'dart:io';

/// 12h 分卷（`logs/live/<stream>-<YYYYMMDD>-<0|1>.log`）的读取与窗口筛选。
///
/// ## 时间语义（2026-12-12 审计后重定义，见 CONTRACT §3）
///
/// 1. **正文时间戳是唯一证据**：每行行首是 UTC（带 `Z`）。窗口判定、导出范围、
///    “这段有没有数据”全部以正文首/末时间戳为准。
/// 2. **文件名只是标签**：`<YYYYMMDD>-<0|1>` 是**创建那一刻的本地墙钟**
///    （Go 侧 `LivePath` 用 `Layout.Location`），0 = 本地 00:00–11:59，
///    1 = 本地 12:00–23:59。设备改时区后旧文件的标签不会自动改写，所以它
///    **不能**被当成“UTC 日期”或“按当前时区重新解释的日期”来算窗口。
/// 3. 没有可解析时间戳的文件（空卷/损坏卷）不参与任何时间窗 —— 没有内容就
///    没有证据可丢；把它当成“覆盖 12 小时”才会真的误导。
///
/// 历史教训：旧实现按 `DateTime.utc(<文件名日期>)` 推算分卷窗口，在 +8 时区
/// 会把**当前正在写的分卷**判成“不在最近 12h 窗口内”而整卷漏掉导出
/// （审计 P0-1）。
class LiveSegment {
  final String name;
  final String stream;

  /// 文件名里的日期（本地墙钟的“日”），只作标签/排序/分组用。
  final DateTime dayUtc;
  final int half;
  final String text;

  const LiveSegment({
    required this.name,
    required this.stream,
    required this.dayUtc,
    required this.half,
    required this.text,
  });

  int get bytes => text.length;

  /// 同一分卷的裁剪副本（导出时按游标裁掉已交付的前缀）。
  /// 只改正文；名字/日期/半卷不变 —— 头里的 `bytes=` 因此永远对应真实正文。
  LiveSegment withText(String newText) => LiveSegment(
    name: name,
    stream: stream,
    dayUtc: dayUtc,
    half: half,
    text: newText,
  );

  /// 正文里的首/末时间戳（原样返回，不改时区）：与 archive 包的 ScanRange 同形。
  (String, String) get range {
    String first = '-';
    String last = '-';
    for (final line in text.split('\n')) {
      final m = _lineTs.firstMatch(line);
      if (m == null) continue;
      if (first == '-') first = m.group(1)!;
      last = m.group(1)!;
    }
    return (first, last);
  }

  /// 真实覆盖区间（UTC）= 全部可信时间戳的 **min..max**。
  ///
  /// 刻意不用 first/last：时钟回拨时首行可能晚于末行，用它们判窗口会漏卷；
  /// min/max 保证“文件里出现过的每一行”都落在区间内。
  (DateTime, DateTime)? get coveredUtc {
    DateTime? min;
    DateTime? max;
    for (final line in text.split('\n')) {
      final m = _lineTs.firstMatch(line);
      if (m == null) continue;
      final ts = _parseUtc(m.group(1)!);
      if (ts == null) continue;
      if (min == null || ts.isBefore(min)) min = ts;
      if (max == null || ts.isAfter(max)) max = ts;
    }
    if (min == null || max == null) return null;
    return (min, max);
  }

  /// 非空但没有任何可信时间戳：按“宁可多带”保守纳入，并由此标记。
  bool get unverified => text.isNotEmpty && coveredUtc == null;

  static DateTime? _parseUtc(String s) {
    if (s == '-' || s.isEmpty) return null;
    // 行首时间是 `YYYY-MM-DD HH:MM:SS`，按 UTC 解释；带 Z 的旧行同样兼容。
    final normalized = s.contains('T') || s.endsWith('Z') ? s : '${s.replaceFirst(' ', 'T')}Z';
    return DateTime.tryParse(normalized)?.toUtc();
  }

  static final _nameRe = RegExp(r'^(.+)-(\d{8})-([01])\.log$');
  static final _lineTs = RegExp(
    r'^(\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}:\d{2})',
  );

  /// 解析文件名；名字不合规返回 null（例如 `.log.1` 历史档不会被当成当日分卷）。
  static LiveSegment? parseName(String name, {String text = ''}) {
    final m = _nameRe.firstMatch(name);
    if (m == null) return null;
    final d = m.group(2)!;
    final year = int.tryParse(d.substring(0, 4));
    final month = int.tryParse(d.substring(4, 6));
    final day = int.tryParse(d.substring(6, 8));
    if (year == null || month == null || day == null) return null;
    final dayUtc = DateTime.utc(year, month, day);
    if (dayUtc.month != month || dayUtc.day != day) return null;
    return LiveSegment(
      name: name,
      stream: m.group(1)!,
      dayUtc: dayUtc,
      half: int.parse(m.group(3)!),
      text: text,
    );
  }
}

/// 分卷是否与 [fromUtc, toUtc) 相交 —— **只看正文时间戳**。
///
/// 空卷/无时间戳的卷返回 false：它没有内容，参与窗口只会制造“我导出了但它
/// 其实是空的”错觉。末尾 +1s 容差让正好落在边界上的最后一行也算进来。
bool intersects(LiveSegment s, DateTime fromUtc, DateTime toUtc) {
  final covered = s.coveredUtc;
  if (covered == null) {
    // 空文件没有内容；非空但无时间戳 → 保守纳入（宁可多带，不静默漏证据）。
    return s.text.isNotEmpty;
  }
  return covered.$1.isBefore(toUtc) &&
      covered.$2.add(const Duration(seconds: 1)).isAfter(fromUtc);
}

/// 本地日标签 → UTC 时间窗。
///
/// 日包按**本地日**切（Go 侧 `Layout.Location` 用 Dart 推下来的偏移），
/// 而分卷正文是 UTC —— 两边必须用同一个偏移换算。注意：这只用于“我要取哪一天”，
/// 具体某个分卷是否落在这天，仍由 `intersects` 按正文时间判定。
(DateTime, DateTime) utcWindowOfLocalDay(DateTime localDay, int offsetMin) {
  final start = DateTime.utc(
    localDay.year,
    localDay.month,
    localDay.day,
  ).subtract(Duration(minutes: offsetMin));
  return (start, start.add(const Duration(days: 1)));
}

/// 某一天（本地日标签）的全部分卷，升序。归档入口用：时间范围是整个自然日。
Future<List<LiveSegment>> collectDaySegments(
  Directory dir,
  DateTime localDay, {
  int offsetMin = 0,
}) {
  final (start, end) = utcWindowOfLocalDay(localDay, offsetMin);
  return collectLiveSegments(
    dir,
    fromUtc: start,
    toUtc: end,
    offsetMin: offsetMin,
  );
}

/// 日包文件名 → 本地日标签（`2026-12-07.log.gz`）。
///
/// 日包名在 Go 侧由 `ArchivePath` 用归档时刻的本地日生成；这里只做**标签解析**，
/// 不把它当成 UTC 日。
DateTime? archiveDayOf(String name) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})\.log\.gz$').firstMatch(name);
  if (m == null) return null;
  final y = int.tryParse(m.group(1)!);
  final mo = int.tryParse(m.group(2)!);
  final d = int.tryParse(m.group(3)!);
  if (y == null || mo == null || d == null) return null;
  final dt = DateTime.utc(y, mo, d);
  if (dt.month != mo || dt.day != d) return null;
  return dt;
}

/// 可归档的日期（降序，**本地日标签**）。
///
/// 两个来源取并集：
///   - `logs/archive/*.log.gz`：已经生成的日包 —— **live 被清掉后只剩它**；
///   - `logs/live/*`：还没归档的分卷。标签取**正文首/末时间戳换成本地日**
///     （内容才是证据；文件名标签在改时区后不可靠）。没有时间戳的卷不产生标签。
Future<List<DateTime>> availableArchiveDays(
  Directory liveDir, {
  Directory? archiveDir,
  int offsetMin = 0,
}) async {
  final days = <DateTime>{};
  if (archiveDir != null) {
    try {
      for (final f in (await archiveDir.list().toList()).whereType<File>()) {
        final d = archiveDayOf(f.uri.pathSegments.last);
        if (d != null) days.add(d);
      }
    } on FileSystemException {
      // 目录不存在：正常的（还没归档过）
    }
  }
  try {
    for (final f in (await liveDir.list().toList()).whereType<File>()) {
      final meta = LiveSegment.parseName(f.uri.pathSegments.last);
      if (meta == null) continue;
      String text;
      try {
        text = await f.readAsString();
      } on FileSystemException {
        continue;
      }
      final seg = meta.withText(text);
      final covered = seg.coveredUtc;
      if (covered == null) continue;
      DateTime localDayOf(DateTime utc) {
        final local = utc.add(Duration(minutes: offsetMin));
        return DateTime.utc(local.year, local.month, local.day);
      }

      days.add(localDayOf(covered.$1));
      days.add(localDayOf(covered.$2));
    }
  } on FileSystemException {
    // 同上
  }
  final out = days.toList()..sort((a, b) => b.compareTo(a));
  return out;
}

/// 读取 [dir] 下与窗口相交的分卷。
///
/// 两段筛选：
///   1. **粗筛（低开销）**：按文件名日期 ±30h 排除明显不在窗口附近的卷。
///      这一步只用来少读文件，**不作为证据**（改名/改时区都不影响结论）。
///   2. **精筛（证据）**：读正文，用首/末时间戳判断是否真的与窗口相交。
///
/// 为什么默认读两遍：上传的一瞬间可能正好跨过 12:00，新半卷在「列目录之后、
/// 读取之前」出现。第二遍只读新出现的文件（按名字去重）。
Future<List<LiveSegment>> collectLiveSegments(
  Directory dir, {
  required DateTime fromUtc,
  required DateTime toUtc,
  int offsetMin = 0,
  int passes = 2,
  Duration passDelay = const Duration(milliseconds: 120),
  Future<void> Function(int completedPass)? onPass,
}) async {
  final seen = <String, LiveSegment>{};
  for (var pass = 0; pass < passes; pass++) {
    List<FileSystemEntity> entries;
    try {
      entries = await dir.list().toList();
    } on FileSystemException {
      return seen.values.toList();
    }
    for (final f in entries.whereType<File>()) {
      final name = f.uri.pathSegments.last;
      final meta = LiveSegment.parseName(name);
      if (meta == null || seen.containsKey(name)) continue;
      if (!_maybeNear(meta, fromUtc, toUtc, offsetMin)) continue;
      String text;
      try {
        text = await f.readAsString();
      } on FileSystemException {
        continue;
      }
      if (text.isEmpty) continue; // 空卷不算“覆盖过一段时间”
      final seg = meta.withText(text);
      if (!intersects(seg, fromUtc, toUtc)) continue;
      seen[name] = seg;
    }
    if (pass + 1 < passes) {
      if (onPass != null) {
        await onPass(pass);
      } else if (passDelay > Duration.zero) {
        await Future<void>.delayed(passDelay);
      }
    }
  }
  final out = seen.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  return out;
}

/// 粗筛：文件名日期（创建时的本地日）是否可能落在窗口附近。
/// 取 ±30h：足够覆盖“本地日标签 vs UTC 窗口”的最大错位（≤14h）再加一整天的余量。
bool _maybeNear(
  LiveSegment m,
  DateTime fromUtc,
  DateTime toUtc,
  int offsetMin,
) {
  final fromLocal = fromUtc.add(Duration(minutes: offsetMin));
  final toLocal = toUtc.add(Duration(minutes: offsetMin));
  final lo = DateTime.utc(fromLocal.year, fromLocal.month, fromLocal.day)
      .subtract(const Duration(hours: 30));
  final hi = DateTime.utc(toLocal.year, toLocal.month, toLocal.day)
      .add(const Duration(hours: 30));
  final label = DateTime.utc(m.dayUtc.year, m.dayUtc.month, m.dayUtc.day);
  return !label.isBefore(lo) && !label.isAfter(hi);
}
