import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/features/reports/presentation/monthly_report_screen.dart';
import 'package:saldovo/features/reports/presentation/reports_screen.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/presentation/transactions_screen.dart';

import '../../test/helpers/database_fixture.dart';
import '../../test/helpers/interaction_helpers.dart';
import '../support/journey_harness.dart';

Future<void> _seedReportData(AppDatabase db, {required int months}) async {
  final DbFixture fx = DbFixture(db);
  await fx.addAccount(id: 'a', name: 'Girokonto');
  await fx.addCategory(id: 'food', name: 'Lebensmittel');
  await fx.addCategory(id: 'rent', name: 'Wohnen');
  await fx.addCategory(id: 'salary', name: 'Gehalt');
  final List<String> reportMonths = <String>[
    '2026-07',
    '2026-08',
    '2026-09',
    '2026-10',
    '2026-11',
  ];
  final List<String> seededMonths = reportMonths.sublist(
    reportMonths.length - months,
  );
  await fx.addTransaction(
    id: 'opening',
    type: TransactionType.adjustment,
    accountId: 'a',
    amountCents: 100000,
    occurredAt: '${seededMonths.first}-01T00:00',
    title: 'Anfangsbestand',
  );
  for (final String month in seededMonths) {
    await fx.addTransaction(
      id: 'income-$month',
      type: TransactionType.income,
      accountId: 'a',
      categoryId: 'salary',
      amountCents: 200000,
      occurredAt: '$month-05T10:00',
      title: 'Gehalt $month',
    );
    await fx.addTransaction(
      id: 'food-$month',
      accountId: 'a',
      categoryId: 'food',
      amountCents: 30000,
      occurredAt: '$month-10T10:00',
      title: 'Einkauf $month',
    );
    await fx.addTransaction(
      id: 'rent-$month',
      accountId: 'a',
      categoryId: 'rent',
      amountCents: 50000,
      occurredAt: '$month-02T10:00',
      title: 'Miete $month',
    );
  }
  if (months == 5) {
    await fx.addBudget(
      id: 'food-budget',
      categoryId: 'food',
      amountCents: 100000,
      effectiveMonth: '2026-10',
    );
    const List<int> bigAmounts = <int>[120000, 110000, 100000, 90000, 80000];
    for (int i = 0; i < bigAmounts.length; i++) {
      await fx.addTransaction(
        id: 'nov-big${i + 1}',
        accountId: 'a',
        categoryId: 'rent',
        amountCents: bigAmounts[i],
        occurredAt: '2026-11-${(15 + i).toString().padLeft(2, '0')}T10:00',
        title: 'Groß ${i + 1}',
      );
    }
  }
}

Future<JourneyHarness> _openReport(WidgetTester tester) async {
  final JourneyClock clock = JourneyClock(DateTime(2026, 12, 15, 12));
  final JourneyHarness h = await JourneyHarness.start(
    tester,
    overrides: <Override>[
      monthlyReportClockProvider.overrideWithValue(() => clock.now),
    ],
    seed: (AppDatabase db) => _seedReportData(db, months: 5),
  );
  await h.tap(dockTab('Auswertungen'));
  await h.waitFor(find.byType(ReportsScreen));
  await h.tap(
    find.byKey(const ValueKey<String>('reports-monthly-report-action')),
  );
  await h.waitFor(find.byType(MonthlyReportScreen));
  await h.waitFor(find.byKey(const ValueKey<String>('report-month-title')));
  return h;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 8: monthly report shows metrics, budget, provisional forecast, '
    'top 5 expenses and category drill-down',
    (WidgetTester tester) async {
      final JourneyHarness h = await _openReport(tester);

      expect(find.text('November 2026'), findsWidgets);
      final Text cashflow = tester.widget<Text>(
        find.byKey(const ValueKey<String>('report-cashflow-amount')),
      );
      expect(cashflow.data, AppFormats.currencyCents(-380000));
      expect(
        find.byKey(const ValueKey<String>('report-savings-rate')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('report-flow-income')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('report-flow-expenses')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('report-flow-cashflow')),
        findsOneWidget,
      );

      expect(
        find.byKey(const ValueKey<String>('report-category-food')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('report-budget-food')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('report-budget-actual-food')),
            )
            .data,
        AppFormats.currencyCents(30000),
      );
      expect(
        find.byKey(const ValueKey<String>('report-forecast-provisional')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('report-forecast-end')),
        findsOneWidget,
      );

      // Top 5 expenses by amount; the base rent/food are not in the top 5.
      for (int i = 1; i <= 5; i++) {
        expect(
          find.byKey(ValueKey<String>('report-largest-nov-big$i')),
          findsOneWidget,
        );
      }
      expect(
        find.byKey(const ValueKey<String>('report-largest-nov-rent')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('report-largest-nov-food')),
        findsNothing,
      );

      // Forecast method sheet opens and closes.
      await h.tap(find.byKey(const ValueKey<String>('report-forecast-info')));
      await h.waitFor(
        find.byKey(const ValueKey<String>('report-forecast-status')),
      );
      await h.tap(find.byKey(const ValueKey<String>('report-forecast-close')));
      await h.waitForGone(
        find.byKey(const ValueKey<String>('report-forecast-status')),
      );

      // Drill-down opens the filtered list for the category/month.
      final Finder foodRow = find.byKey(
        const ValueKey<String>('report-category-food'),
      );
      await tester.ensureVisible(foodRow);
      await h.pump(cycles: 2);
      await h.tap(foodRow);
      await h.waitFor(find.byType(TransactionsScreen));
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-category')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-period')),
        findsOneWidget,
      );
      await h.waitFor(
        find.byKey(const ValueKey<String>('transaction-row-food-2026-11')),
      );

      // Top-5 largest-expense drill-down opens the transaction detail sheet.
      await h.tap(dockTab('Auswertungen'));
      await h.waitFor(find.byType(ReportsScreen));
      await h.tap(
        find.byKey(const ValueKey<String>('reports-monthly-report-action')),
      );
      await h.waitFor(find.byType(MonthlyReportScreen));
      await h.tap(
        find.byKey(const ValueKey<String>('report-largest-nov-big1')),
      );
      await h.waitFor(
        find.byKey(const ValueKey<String>('transaction-detail-title')),
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('transaction-detail-title')),
            )
            .data,
        'Groß 1',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await h.waitForGone(
        find.byKey(const ValueKey<String>('transaction-detail-title')),
      );

      // Budget-row drill-down opens the filtered list for the budget category.
      await h.tap(find.byKey(const ValueKey<String>('report-budget-food')));
      await h.waitFor(find.byType(TransactionsScreen));
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-category')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transactions-filter-chip-period')),
        findsOneWidget,
      );
      await h.waitFor(
        find.byKey(const ValueKey<String>('transaction-row-food-2026-11')),
      );
    },
  );

  testWidgets(
    'journey 8: monthly report with fewer than three completed months shows '
    'no forecast and explains why',
    (WidgetTester tester) async {
      final JourneyClock clock = JourneyClock(DateTime(2026, 12, 15, 12));
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        overrides: <Override>[
          monthlyReportClockProvider.overrideWithValue(() => clock.now),
        ],
        seed: (AppDatabase db) => _seedReportData(db, months: 2),
      );
      await h.tap(dockTab('Auswertungen'));
      await h.waitFor(find.byType(ReportsScreen));
      await h.tap(
        find.byKey(const ValueKey<String>('reports-monthly-report-action')),
      );
      await h.waitFor(find.byType(MonthlyReportScreen));
      await h.waitFor(
        find.byKey(const ValueKey<String>('report-forecast-note')),
      );

      expect(
        find.byKey(const ValueKey<String>('report-forecast-provisional')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('report-legend-forecast')),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('report-forecast-end')),
            )
            .data,
        '—',
      );
      expect(find.textContaining('Noch keine Prognose'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('report-budget-food')),
        findsNothing,
      );
    },
  );
}
