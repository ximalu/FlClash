import 'package:fl_clash/common/fixed.dart';
import 'package:fl_clash/common/log_retention.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final cutoff = DateTime(2026, 12, 8, 12, 0);

  test('retainSince drops entries before cutoff and keeps capacity', () {
    final logs = FixedList<DateTime>(
      5000,
      list: [
        DateTime(2026, 12, 8, 11, 49, 59),
        DateTime(2026, 12, 8, 11, 50),
        DateTime(2026, 12, 8, 12, 0),
        DateTime(2026, 12, 8, 12, 5),
      ],
    );

    final kept = retainSince<DateTime>(logs, cutoff, (time) => time);

    expect(kept.length, 2);
    expect(kept.maxLength, 5000);
    expect(kept[0], DateTime(2026, 12, 8, 12, 0));
    expect(kept[1], DateTime(2026, 12, 8, 12, 5));
  });

  test('retainSince keeps entries whose timestamp cannot be parsed', () {
    final logs = FixedList<String>(10, list: ['bad', 'ok']);

    final kept = retainSince<String>(
      logs,
      cutoff,
      (item) => item == 'ok' ? DateTime(2026, 12, 8, 12, 1) : null,
    );

    expect(kept.list, ['bad', 'ok']);
  });

  test('retainSince parses the app log timestamp format', () {
    final logs = FixedList<String>(
      5000,
      list: ['2026-12-08 11:59:00', '2026-12-08 12:05:00'],
    );

    final kept = retainSince<String>(
      logs,
      cutoff,
      (item) => DateTime.tryParse(item),
    );

    expect(kept.list, ['2026-12-08 12:05:00']);
  });

  test('logExportOverlap is ten minutes', () {
    expect(logExportOverlap, const Duration(minutes: 10));
  });
}
