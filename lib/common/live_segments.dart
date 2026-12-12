import 'dart:async';
import 'dart:io';

/// 12h 分卷（`logs/live/<stream>-<YYYYMMDD>-<0|1>.log`）的读取与窗口筛选。
///
/// 为什么单独一个文件：这段逻辑要能被单测覆盖，而「上传时恰好换卷」正是它最容易
/// 出错的地方 —— 列表拿到之后、读取之前新卷出现，只读一遍就会漏掉它。
///
/// 两个约定（与 Go 侧 logarchive 一致，不许各写一套）：
/// 1. 文件名里的日期/半卷是 **UTC**（Android 上 Go 的 Local 就是 UTC）；
/// 2. 0 = 00:00–11:59 UTC，1 = 12:00–23:59 UTC。
class LiveSegment {
  final String name;
  final String stream;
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

  DateTime get startUtc => dayUtc.add(Duration(hours: half * 12));
  DateTime get endUtc => startUtc.add(const Duration(hours: 12));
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

  /// 首/末时间戳（原样返回，不改时区）：与 archive 包的 ScanRange 同形。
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

/// 分卷的时间窗是否与 [fromUtc, toUtc) 相交（用来决定「最近 12 小时」到底含哪些卷）。
bool intersects(LiveSegment s, DateTime fromUtc, DateTime toUtc) =>
    s.startUtc.isBefore(toUtc) && s.endUtc.isAfter(fromUtc);

/// 本地日标签 → UTC 时间窗。
///
/// 日包按**本地日**切（Go 侧 `Layout.Location` 用 Dart 推下来的偏移），
/// 而分卷文件名仍是 UTC —— 两边必须用同一个偏移换算，否则 +8 时区会错 8 小时，
/// 导出的“某一天”实际上是本地 08:00 到次日 08:00。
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
  return collectLiveSegments(dir, fromUtc: start, toUtc: end);
}

/// 日包文件名 → UTC 日期（`2026-12-07.log.gz`）。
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
///   - `logs/archive/*.log.gz`：已经生成的日包 —— **live 被清掉后只剩它**，
///     只看 live 的话“前天的归档”就永远选不到了（日包还在也没用）；
///   - `logs/live/*`：还没归档、或今天/昨天的分卷（文件名是 UTC，要按
///     [offsetMin] 换成本地日标签；一个半卷可能跨两个本地日，两边都列）。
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
      DateTime localDayOf(DateTime utc) {
        final local = utc.add(Duration(minutes: offsetMin));
        return DateTime.utc(local.year, local.month, local.day);
      }

      days.add(localDayOf(meta.startUtc));
      days.add(localDayOf(meta.endUtc.subtract(const Duration(seconds: 1))));
    }
  } on FileSystemException {
    // 同上
  }
  final out = days.toList()..sort((a, b) => b.compareTo(a));
  return out;
}

/// 读取 [dir] 下与窗口相交的分卷。
///
/// 为什么默认读两遍：上传的一瞬间可能正好跨过 12:00，新半卷在「列目录之后、
/// 读取之前」出现。第二遍只读新出现的文件（按名字去重），所以：
///   - 换卷不会漏掉新卷；
///   - 已读过的文件不会重复计入（也不会读到两倍内容）。
/// 文件是 append-only 的，读到的永远是某个前缀。header 里的 `bytes=` 只证明
/// “这份导出里该段实际包含多少字节”，可以用它对账 header 与正文、识别截断；
/// **不能**当作“该卷完整”的证明 —— 活动卷在导出时本来就没有固定终态。
Future<List<LiveSegment>> collectLiveSegments(
  Directory dir, {
  required DateTime fromUtc,
  required DateTime toUtc,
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
      if (!intersects(meta, fromUtc, toUtc)) continue;
      String text;
      try {
        text = await f.readAsString();
      } on FileSystemException {
        continue;
      }
      seen[name] = LiveSegment(
        name: meta.name,
        stream: meta.stream,
        dayUtc: meta.dayUtc,
        half: meta.half,
        text: text,
      );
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
