import 'package:fl_clash/providers/log_library.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LogLibraryState', () {
    test('usedBytes = live + archive', () {
      const state = LogLibraryState(liveBytes: 1024, archiveBytes: 4096);
      expect(state.usedBytes, 5120);
    });

    test('coverageLabel 用日包天数而不是 live', () {
      const state = LogLibraryState(
        archives: 3,
        oldestDay: '2026-12-09',
        newestDay: '2026-12-11',
      );
      expect(state.coverageLabel, '2026-12-09 至 2026-12-11（3 天）');
    });

    test('没有日包时 coverageLabel 为 null（不许把 live 当覆盖）', () {
      const state = LogLibraryState(liveBytes: 123, archives: 0);
      expect(state.coverageLabel, isNull);
    });

    test('clone 只覆盖给出的字段', () {
      const state = LogLibraryState(
        budgetMiB: 64,
        liveBytes: 10,
        oldestDay: '2026-12-01',
        newestDay: '2026-12-02',
        archives: 2,
      );
      final next = state.clone(loading: false, exceeded: true);
      expect(next.loading, isFalse);
      expect(next.exceeded, isTrue);
      expect(next.budgetMiB, 64);
      expect(next.liveBytes, 10);
      expect(next.archives, 2);
    });

    test('档位表是 9 档且递增', () {
      expect(logBudgetStepsMiB.length, 9);
      for (var i = 1; i < logBudgetStepsMiB.length; i++) {
        expect(logBudgetStepsMiB[i], greaterThan(logBudgetStepsMiB[i - 1]));
      }
      expect(logBudgetStepsMiB[logBudgetDefaultIndex], 64);
    });
  });
}
