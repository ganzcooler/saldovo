import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/budgets/domain/budget.dart';
import 'package:saldovo/features/categories/domain/category.dart';
import 'package:saldovo/features/reports/domain/monthly_report.dart';
import 'package:saldovo/features/reports/domain/monthly_report_calculations.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_statistics.dart';

Category _category(String id, String name, {bool archived = false}) {
  return Category(
    id: id,
    name: name,
    icon: 'shopping_cart',
    color: '#1E5B45',
    archivedAt: archived ? DateTime.utc(2026, 1, 1) : null,
  );
}

TransactionPeriodTotals _totals({
  int income = 0,
  int expense = 0,
  int adjustment = 0,
  int count = 0,
}) {
  return TransactionPeriodTotals(
    incomeCents: income,
    expenseCents: expense,
    adjustmentCents: adjustment,
    count: count,
  );
}

Map<String?, CategoryMonthTotals> _categoryTotals(
  Map<String?, List<int>> values,
) {
  return <String?, CategoryMonthTotals>{
    for (final MapEntry<String?, List<int>> entry in values.entries)
      entry.key: CategoryMonthTotals(
        expenseCents: entry.value[0],
        incomeCents: entry.value[1],
      ),
  };
}

MonthlyReport _report({
  String month = '2026-11',
  String today = '2026-12-16',
  String? firstLedgerMonth = '2026-01',
  TransactionPeriodTotals? currentTotals,
  TransactionPeriodTotals? previousTotals,
  Map<String?, CategoryMonthTotals>? currentCategoryTotals,
  Map<String?, CategoryMonthTotals>? previousCategoryTotals,
  List<Category> categories = const <Category>[],
  List<Budget> budgets = const <Budget>[],
  int netWorthStartCents = 0,
  Map<String, int> trendEndCents = const <String, int>{'2026-11': 0},
  Map<String, int> cashflowByMonth = const <String, int>{},
  List<Transaction> topExpenses = const <Transaction>[],
}) {
  return buildMonthlyReport(
    month: month,
    today: today,
    firstLedgerMonth: firstLedgerMonth,
    currentTotals: currentTotals ?? _totals(count: 1),
    previousTotals: previousTotals ?? _totals(),
    currentCategoryTotals:
        currentCategoryTotals ?? const <String?, CategoryMonthTotals>{},
    previousCategoryTotals:
        previousCategoryTotals ?? const <String?, CategoryMonthTotals>{},
    categories: categories,
    effectiveBudgets: budgets,
    netWorthStartCents: netWorthStartCents,
    trendEndCents: trendEndCents,
    cashflowByMonth: cashflowByMonth,
    topExpenses: topExpenses,
    uncategorizedName: 'Ohne Kategorie',
  );
}

void main() {
  group('month helpers', () {
    test('shifts months across year boundaries', () {
      expect(shiftReportMonth('2026-01', -1), '2025-12');
      expect(shiftReportMonth('2025-12', 1), '2026-01');
      expect(shiftReportMonth('2026-12', 12), '2027-12');
      expect(shiftReportMonth('2026-03', -14), '2025-01');
      expect(lastCompletedReportMonth(DateTime(2026, 1, 5)), '2025-12');
      expect(lastCompletedReportMonth(DateTime(2026, 12, 31)), '2026-11');
    });

    test('lists between months inclusively and supports gaps', () {
      expect(reportMonthsBetween('2026-10', '2027-02'), <String>[
        '2026-10',
        '2026-11',
        '2026-12',
        '2027-01',
        '2027-02',
      ]);
      expect(reportMonthsBetween('2026-11', '2026-11'), <String>['2026-11']);
      expect(reportMonthsBetween('2026-12', '2026-11'), isEmpty);
    });

    test('caps trend at 12 months and history at first ledger month', () {
      expect(
        reportTrendMonths(month: '2026-11', firstLedgerMonth: '2025-01'),
        <String>[
          '2025-12',
          '2026-01',
          '2026-02',
          '2026-03',
          '2026-04',
          '2026-05',
          '2026-06',
          '2026-07',
          '2026-08',
          '2026-09',
          '2026-10',
          '2026-11',
        ],
      );
      expect(
        reportTrendMonths(month: '2026-03', firstLedgerMonth: '2026-01'),
        <String>['2026-01', '2026-02', '2026-03'],
      );
      expect(
        reportTrendMonths(month: '2026-11', firstLedgerMonth: null),
        <String>['2026-11'],
      );
    });

    test(
      'forecast months use first ledger month and exclude earlier months',
      () {
        expect(
          reportForecastMonths(month: '2026-11', firstLedgerMonth: '2026-08'),
          <String>['2026-08', '2026-09', '2026-10', '2026-11'],
        );
        expect(
          reportForecastMonths(month: '2026-11', firstLedgerMonth: '2025-01'),
          <String>[
            '2026-06',
            '2026-07',
            '2026-08',
            '2026-09',
            '2026-10',
            '2026-11',
          ],
        );
        expect(
          reportForecastMonths(month: '2026-11', firstLedgerMonth: '2026-12'),
          isEmpty,
        );
        expect(
          reportForecastMonths(month: '2026-11', firstLedgerMonth: null),
          isEmpty,
        );
      },
    );

    test('earliest selectable month handles missing and future ledger', () {
      expect(
        reportEarliestSelectableMonth(
          firstLedgerMonth: '2025-03',
          lastCompletedMonth: '2026-11',
        ),
        '2025-03',
      );
      expect(
        reportEarliestSelectableMonth(
          firstLedgerMonth: '2026-12',
          lastCompletedMonth: '2026-11',
        ),
        '2026-11',
      );
      expect(
        reportEarliestSelectableMonth(
          firstLedgerMonth: null,
          lastCompletedMonth: '2026-11',
        ),
        '2026-11',
      );
    });
  });

  group('comparison, savings rate and median', () {
    test(
      'full-month comparison percentage uses absolute previous baseline',
      () {
        expect(
          reportComparisonPercent(currentCents: 1200, previousCents: 1000),
          closeTo(20, 0.0001),
        );
        expect(
          reportComparisonPercent(currentCents: 395, previousCents: 1000),
          closeTo(-60.5, 0.0001),
        );
        expect(
          reportComparisonPercent(currentCents: -500, previousCents: -1000),
          50,
        );
        expect(
          reportComparisonPercent(currentCents: 100, previousCents: 0),
          isNull,
        );
        expect(
          reportComparisonPercent(currentCents: 0, previousCents: 0),
          isNull,
        );
      },
    );

    test('savings rate is undefined without income and allows negatives', () {
      expect(
        reportSavingsRatePercent(cashflowCents: 730, incomeCents: 10000),
        7.3,
      );
      expect(
        reportSavingsRatePercent(cashflowCents: -5000, incomeCents: 10000),
        -50,
      );
      expect(
        reportSavingsRatePercent(cashflowCents: 0, incomeCents: 0),
        isNull,
      );
      expect(
        reportSavingsRatePercent(cashflowCents: -100, incomeCents: -10),
        isNull,
      );
    });

    test('median rounds an even middle average half away from zero', () {
      expect(medianRoundedCents(<int>[500, 100, 300]), 300);
      expect(medianRoundedCents(<int>[100, 200]), 150);
      expect(medianRoundedCents(<int>[100, 101]), 101);
      expect(medianRoundedCents(<int>[-100, -101]), -101);
      expect(medianRoundedCents(<int>[-500, 0, 100, 200]), 50);
      expect(medianRoundedCents(<int>[-3, -2]), -3);
      expect(medianRoundedCents(<int>[-4, -3]), -4);
    });
  });

  group('category rows', () {
    test('includes all active categories incl uncategorized, sorted net desc and name', () {
      final MonthlyReport report = _report(
        categories: <Category>[
          _category('rent', 'Wohnen'),
          _category('food', 'Lebensmittel'),
          _category('salary', 'Gehalt'),
          _category('zero', 'Null'),
          _category('archived', 'Alt', archived: true),
        ],
        currentCategoryTotals: _categoryTotals(<String?, List<int>>{
          'rent': <int>[10000, 0],
          'food': <int>[3000, 0],
          'zero': <int>[1000, 1000],
          'salary': <int>[0, 250000],
          'archived': <int>[500, 0],
          null: <int>[700, 0],
        }),
        previousCategoryTotals: _categoryTotals(<String?, List<int>>{
          'rent': <int>[9000, 0],
          'food': <int>[4000, 0],
        }),
      );

      expect(
        report.categoryRows.map((ReportCategoryRow row) => row.categoryId),
        <String?>['rent', 'food', null, 'archived', 'zero', 'salary'],
      );
      expect(report.categoryMaxPositiveNetCents, 10000);
      final ReportCategoryRow rent = report.categoryRows[0];
      expect(rent.netExpenseCents, 10000);
      expect(rent.previousActive, isTrue);
      expect(rent.previousNetCents, 9000);
      expect(rent.barFraction(report.categoryMaxPositiveNetCents), 1);
      final ReportCategoryRow zero = report.categoryRows[4];
      expect(zero.netExpenseCents, 0);
      expect(zero.expenseCents, 1000);
      expect(zero.incomeCents, 1000);
      expect(
        report.expenseCategoryRows.map((ReportCategoryRow r) => r.categoryId),
        <String?>['rent', 'food', null, 'archived', 'zero'],
      );
      expect(
        report.incomeCategoryRows.map((ReportCategoryRow r) => r.categoryId),
        <String>['salary'],
      );
      final ReportCategoryRow salary = report.incomeCategoryRows.single;
      expect(salary.netExpenseCents, -250000);
      expect(salary.barFraction(report.categoryMaxPositiveNetCents), 0);
    });

    test('marks previous inactive and absent previous month per row', () {
      final MonthlyReport withPrevious = _report(
        categories: <Category>[_category('a', 'A'), _category('b', 'B')],
        currentCategoryTotals: _categoryTotals(<String?, List<int>>{
          'a': <int>[1000, 0],
          'b': <int>[2000, 0],
        }),
        previousCategoryTotals: _categoryTotals(<String?, List<int>>{
          'a': <int>[500, 0],
        }),
      );
      expect(withPrevious.hasPreviousMonth, isTrue);
      final ReportCategoryRow a = withPrevious.categoryRows.firstWhere(
        (r) => r.categoryId == 'a',
      );
      final ReportCategoryRow b = withPrevious.categoryRows.firstWhere(
        (r) => r.categoryId == 'b',
      );
      expect(a.previousActive, isTrue);
      expect(a.previousNetCents, 500);
      expect(b.previousActive, isFalse);
      expect(b.previousNetCents, 0);

      final MonthlyReport firstMonth = _report(
        month: '2026-01',
        firstLedgerMonth: '2026-01',
        categories: <Category>[_category('a', 'A')],
        currentCategoryTotals: _categoryTotals(<String?, List<int>>{
          'a': <int>[1000, 0],
        }),
      );
      expect(firstMonth.hasPreviousMonth, isFalse);
      expect(firstMonth.categoryRows.single.previousActive, isFalse);
    });

    test('ties sort German names ascending', () {
      final MonthlyReport report = _report(
        categories: <Category>[
          _category('z', 'Zoo'),
          _category('ae', 'Äpfel'),
          _category('m', 'Möhre'),
        ],
        currentCategoryTotals: _categoryTotals(<String?, List<int>>{
          'z': <int>[500, 0],
          'ae': <int>[500, 0],
          'm': <int>[500, 0],
        }),
      );
      expect(
        report.categoryRows.map((ReportCategoryRow row) => row.category?.name),
        <String>['Äpfel', 'Möhre', 'Zoo'],
      );
    });
  });

  group('budget rows', () {
    test('only effective budgets, sorted by actual desc then name', () {
      final List<Category> categories = <Category>[
        _category('a', 'A'),
        _category('b', 'B', archived: true),
        _category('c', 'C'),
      ];
      final MonthlyReport report = _report(
        categories: categories,
        currentCategoryTotals: _categoryTotals(<String?, List<int>>{
          'a': <int>[500, 0],
          'b': <int>[0, 3000],
          'c': <int>[500, 0],
        }),
        previousCategoryTotals: _categoryTotals(<String?, List<int>>{
          'a': <int>[900, 0],
          'b': <int>[0, 0],
        }),
        budgets: <Budget>[
          const Budget(
            id: 'ba',
            categoryId: 'a',
            amountCents: 1000,
            effectiveMonth: '2026-11',
          ),
          const Budget(
            id: 'bb',
            categoryId: 'b',
            amountCents: 2000,
            effectiveMonth: '2026-10',
          ),
          const Budget(
            id: 'bc',
            categoryId: 'c',
            amountCents: 700,
            effectiveMonth: '2026-11',
          ),
        ],
      );

      expect(report.budgetRows.map((r) => r.categoryId), <String>[
        'a',
        'c',
        'b',
      ]);
      final ReportBudgetRow a = report.budgetRows.first;
      expect(a.isNewInMonth, isTrue);
      expect(a.actualCents, 500);
      expect(a.previousActualCents, 900);
      expect(a.remainingCents, 500);
      expect(a.percent, 50);
      expect(a.isOverBudget, isFalse);
      expect(a.barFraction, 0.5);

      final ReportBudgetRow b = report.budgetRows.last;
      expect(b.archived, isTrue);
      expect(b.actualCents, -3000);
      expect(b.isNewInMonth, isFalse);
      expect(b.remainingCents, 5000);
      expect(b.percent, -150);
      expect(b.isOverBudget, isFalse);
      expect(b.barFraction, 0);
      expect(b.previousActualCents, 0);
      expect(report.budgetRows[1].isNewInMonth, isTrue);
    });

    test(
      'no effective budgets yields empty section and no previous actual',
      () {
        final MonthlyReport report = _report(
          categories: <Category>[_category('a', 'A')],
          currentCategoryTotals: _categoryTotals(<String?, List<int>>{
            'a': <int>[1000, 0],
          }),
          budgets: const <Budget>[],
        );
        expect(report.budgetRows, isEmpty);

        final MonthlyReport first = _report(
          month: '2026-01',
          firstLedgerMonth: '2026-01',
          categories: <Category>[_category('a', 'A')],
          budgets: const <Budget>[
            Budget(
              id: 'ba',
              categoryId: 'a',
              amountCents: 1000,
              effectiveMonth: '2026-01',
            ),
          ],
        );
        expect(first.budgetRows.single.previousActualCents, isNull);
        expect(first.budgetRows.single.isOverBudget, isFalse);
      },
    );
  });

  group('forecast and wealth', () {
    test('under 3 months has no forecast', () {
      final MonthlyForecast forecast = buildMonthlyForecast(
        selectedMonth: '2026-02',
        firstLedgerMonth: '2026-01',
        anchorCents: 10000,
        cashflowByMonth: <String, int>{'2026-01': 1000, '2026-02': -500},
      );
      expect(forecast.status, ForecastStatus.unavailable);
      expect(forecast.months, hasLength(2));
      expect(forecast.months.map((m) => m.cashflowCents), <int>[1000, -500]);
      expect(forecast.medianCashflowCents, isNull);
      expect(forecast.points, isEmpty);
    });

    test('3 to 5 months is provisional and fills gaps with zero', () {
      final MonthlyForecast forecast = buildMonthlyForecast(
        selectedMonth: '2026-05',
        firstLedgerMonth: '2026-01',
        anchorCents: 50000,
        cashflowByMonth: <String, int>{
          '2026-01': 1000,
          '2026-03': 3000,
          '2026-05': -1000,
        },
      );
      expect(forecast.status, ForecastStatus.provisional);
      expect(forecast.months.map((m) => m.month), <String>[
        '2026-01',
        '2026-02',
        '2026-03',
        '2026-04',
        '2026-05',
      ]);
      expect(forecast.months.map((m) => m.cashflowCents), <int>[
        1000,
        0,
        3000,
        0,
        -1000,
      ]);
      expect(forecast.medianCashflowCents, 0);
      expect(forecast.points, hasLength(12));
      expect(forecast.points.first.month, '2026-06');
      expect(forecast.points.first.valueCents, 50000);
      expect(forecast.points.last.month, '2027-05');
      expect(forecast.points.last.valueCents, 50000);
    });

    test(
      '6 months available uses median and writes forward without interest',
      () {
        final Map<String, int> cashflows = <String, int>{
          '2025-12': 999999,
          '2026-06': 42000,
          '2026-07': 31000,
          '2026-08': -24000,
          '2026-09': 38000,
          '2026-10': 49000,
          '2026-11': 77225,
        };
        final MonthlyForecast forecast = buildMonthlyForecast(
          selectedMonth: '2026-11',
          firstLedgerMonth: '2017-01',
          anchorCents: 2486042,
          cashflowByMonth: cashflows,
        );
        expect(forecast.status, ForecastStatus.available);
        expect(forecast.months, hasLength(6));
        expect(forecast.months.first.month, '2026-06');
        expect(forecast.months.last.month, '2026-11');
        expect(forecast.medianCashflowCents, 40000);
        expect(forecast.points.first.n, 1);
        expect(forecast.points.first.valueCents, 2526042);
        expect(forecast.points.last.n, 12);
        expect(forecast.points.last.month, '2027-11');
        expect(forecast.points.last.valueCents, 2966042);
      },
    );

    test('builder wires trend, wealth reconciliation and top expenses', () {
      final Category archived = _category('arch', 'Alt', archived: true);
      final MonthlyReport report = _report(
        month: '2026-11',
        firstLedgerMonth: '2025-12',
        currentTotals: _totals(
          income: 431250,
          expense: 354025,
          adjustment: 30000,
          count: 5,
        ),
        categories: <Category>[archived],
        netWorthStartCents: 1000000,
        trendEndCents: const <String, int>{
          '2025-12': 900000,
          '2026-01': 900000,
          '2026-02': 900000,
          '2026-03': 900000,
          '2026-04': 900000,
          '2026-05': 900000,
          '2026-06': 900000,
          '2026-07': 900000,
          '2026-08': 900000,
          '2026-09': 900000,
          '2026-10': 1000000,
          '2026-11': 1072250,
        },
        topExpenses: <Transaction>[
          const Transaction(
            id: 'tx1',
            type: TransactionType.expense,
            amountCents: 10000,
            occurredAt: '2026-11-10T10:00',
            accountId: 'a',
            categoryId: 'arch',
            title: 'Miete',
          ),
          const Transaction(
            id: 'tx2',
            type: TransactionType.expense,
            amountCents: 5000,
            occurredAt: '2026-11-05T10:00',
            accountId: 'a',
            title: 'Ohne',
          ),
        ],
      );
      expect(report.cashflowCents, 77225);
      expect(report.wealthDeltaCents, 72250);
      expect(report.adjustmentCents, 30000);
      expect(report.hasAdjustments, isTrue);
      expect(report.trend, hasLength(12));
      expect(report.trend.first.month, '2025-12');
      expect(report.trend.last.endCents, 1072250);
      expect(report.forecast.anchorCents, 1072250);
      expect(report.largestExpenses, hasLength(2));
      expect(report.largestExpenses.first.category, same(archived));
      expect(report.largestExpenses.last.category, isNull);
    });

    test('empty month derives empty report and only selected trend point', () {
      final MonthlyReport report = _report(
        month: '2026-11',
        firstLedgerMonth: '2026-10',
        currentTotals: _totals(count: 0),
        trendEndCents: const <String, int>{'2026-10': 500, '2026-11': 500},
      );
      expect(report.cashflowCents, 0);
      expect(report.currentMonthEmpty, isTrue);
      expect(report.categoryRows, isEmpty);
      expect(report.trend, hasLength(2));
      expect(report.forecast.status, ForecastStatus.unavailable);
    });
  });
}
