import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/features/reports/presentation/monthly_report_provider.dart';

import '../../helpers/benchmark_metrics.dart';
import '../../helpers/performance_seed.dart';

Future<int> _medianReportMillis(
  AppDatabase db,
  String month, {
  required String metricName,
}) async {
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[appDatabaseProvider.overrideWithValue(db)],
  );
  addTearDown(container.dispose);
  final MonthlyReportQuery query = (
    month: month,
    today: '2026-12-16',
    uncategorizedName: 'Ohne Kategorie',
  );
  // Warm up SQLite cache, Dart JIT and category queries.
  await container.read(monthlyReportProvider(query).future);
  final List<int> elapsed = <int>[];
  for (int i = 0; i < 3; i++) {
    container.invalidate(monthlyReportProvider(query));
    final Stopwatch stopwatch = Stopwatch()..start();
    await container.read(monthlyReportProvider(query).future);
    stopwatch.stop();
    elapsed.add(stopwatch.elapsedMilliseconds);
  }
  elapsed.sort();
  final int median = elapsed[1];
  recordMetric(metricName, median);
  return median;
}

void main() {
  test(
    'monthly report stays under 300 ms for 50k bookings over ten years',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      await seedPerformanceDatabase(db);

      final int millis = await _medianReportMillis(
        db,
        '2026-11',
        metricName: 'monthly_report_normal_median_ms',
      );
      expect(millis, lessThan(300));
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );

  test(
    'monthly report stays under 300 ms in worst case (all 50k in one month)',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      await seedPerformanceDatabase(db, worstCaseSingleMonth: true);

      final int millis = await _medianReportMillis(
        db,
        '2026-11',
        metricName: 'monthly_report_worst_case_median_ms',
      );
      expect(millis, lessThan(300));
    },
    timeout: const Timeout(Duration(minutes: 3)),
    tags: 'benchmark',
  );
}
