import 'package:drift/drift.dart' show Batch, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/features/reports/presentation/monthly_report_provider.dart';

import '../../helpers/benchmark_metrics.dart';
import '../../helpers/database_fixture.dart';

Future<void> _seed50k(AppDatabase db, {required bool worstCase}) async {
  final DbFixture fx = DbFixture(db);
  final String account = (await fx.addAccount(
    id: 'account-1',
    name: 'Girokonto',
  )).id;
  final String target = (await fx.addAccount(
    id: 'account-2',
    name: 'Sparkonto',
    sortOrder: 1,
  )).id;
  final List<String> categories = <String>[
    for (int i = 0; i < 12; i++)
      (await fx.addCategory(id: 'category-$i', name: 'Kategorie $i')).id,
  ];
  await db.batch((Batch batch) {
    for (int i = 0; i < 50000; i++) {
      final String occurredAt;
      if (worstCase) {
        final int day = (i % 28) + 1;
        final int hour = i % 24;
        final int minute = i % 60;
        occurredAt =
            '2026-11-${day.toString().padLeft(2, '0')}T'
            '${hour.toString().padLeft(2, '0')}:'
            '${minute.toString().padLeft(2, '0')}';
      } else {
        final int year = 2017 + (i ~/ 5000);
        final int month = (i % 12) + 1;
        final int day = (i % 28) + 1;
        final int hour = i % 24;
        final int minute = i % 60;
        occurredAt =
            '${year.toString().padLeft(4, '0')}-'
            '${month.toString().padLeft(2, '0')}-'
            '${day.toString().padLeft(2, '0')}T'
            '${hour.toString().padLeft(2, '0')}:'
            '${minute.toString().padLeft(2, '0')}';
      }
      final bool income = i % 7 == 0;
      final bool transfer = !income && i % 13 == 0;
      batch.insert(
        db.transactions,
        TransactionsCompanion.insert(
          id: '00000000-0000-7000-8000-${i.toString().padLeft(12, '0')}',
          type: transfer
              ? 'transfer'
              : income
              ? 'income'
              : 'expense',
          amountCents: 100 + (i * 37) % 90000,
          occurredAt: occurredAt,
          accountId: account,
          targetAccountId: Value(transfer ? target : null),
          categoryId: Value(
            transfer ? null : categories[i % categories.length],
          ),
          title: 'Buchung $i',
        ),
      );
    }
  });
}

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
      await _seed50k(db, worstCase: false);

      final int millis = await _medianReportMillis(
        db,
        '2026-11',
        metricName: 'monthly_report_normal_median_ms',
      );
      expect(millis, lessThan(300));
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'monthly report stays under 300 ms in worst case (all 50k in one month)',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      await _seed50k(db, worstCase: true);

      final int millis = await _medianReportMillis(
        db,
        '2026-11',
        metricName: 'monthly_report_worst_case_median_ms',
      );
      expect(millis, lessThan(300));
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
