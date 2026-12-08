import 'fixed.dart';

/// 导出成功后保留的重叠窗。
///
/// 内存缓冲里的日志已经随导出包上传，若不裁剪，下一份导出会把整条缓冲
/// （ZeroTier 页签 5000 条 ≈ 12 h）再打包一次，造成相邻导出大面积重叠、
/// 同一段数据重复进研究样本。保留最近这一段只作衔接，避免两次导出边界断档。
const logExportOverlap = Duration(minutes: 10);

/// 只保留 [cutoff] 之后的条目，容量沿用原 [FixedList.maxLength]。
///
/// [timestamp] 解析失败（返回 null）时保留该条：宁可多带一点，也不丢证据。
FixedList<T> retainSince<T>(
  FixedList<T> logs,
  DateTime cutoff,
  DateTime? Function(T item) timestamp,
) {
  final kept = logs.list
      .where((item) {
        final time = timestamp(item);
        return time == null || !time.isBefore(cutoff);
      })
      .toList(growable: false);
  return FixedList(logs.maxLength, list: kept);
}
