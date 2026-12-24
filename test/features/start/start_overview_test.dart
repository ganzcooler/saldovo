import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/budgets/domain/budget.dart';
import 'package:saldovo/features/categories/domain/category.dart';
import 'package:saldovo/features/start/domain/start_overview.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

Category _category(String id, String name, {bool archived = false}) {
  return Category(
    id: id,
    name: name,
    icon: 'shopping_cart',
    color: '#1E5B45',
    archivedAt: archived ? DateTime.utc(2026, 1, 1) : null,
  );
}

void main() {
  group('startMonthWindow', () {
    test('uses day 1 to today against the same previous-month days', () {
      final StartMonthWindow window = startMonthWindow(DateTime(2026, 12, 12));
      expect(window.currentFromDate, '2026-12-01');
      expect(window.currentToDate, '2026-12-12');
      expect(window.previousFromDate, '2026-11-01');
      expect(window.previousToDate, '2026-11-12');
    });

    test('caps previous month at its last day and crosses year bounds', () {
      final StartMonthWindow march = startMonthWindow(DateTime(2026, 3, 31));
      expect(march.currentFromDate, '2026-03-01');
      expect(march.currentToDate, '2026-03-31');
      expect(march.previousFromDate, '2026-02-01');
      expect(march.previousToDate, '2026-02-28');

      final StartMonthWindow january = startMonthWindow(DateTime(2026, 1, 31));
      expect(january.previousFromDate, '2025-12-01');
      expect(january.previousToDate, '2025-12-31');
    });

    test('handles a single-day previous period and leap years', () {
      final StartMonthWindow first = startMonthWindow(DateTime(2026, 12, 1));
      expect(first.previousFromDate, '2026-11-01');
      expect(first.previousToDate, '2026-11-01');

      final StartMonthWindow leap = startMonthWindow(DateTime(2024, 3, 31));
      expect(leap.previousFromDate, '2024-02-01');
      expect(leap.previousToDate, '2024-02-29');
    });
  });

  group('comparison and savings calculations', () {
    test('missing previous value is undefined', () {
      expect(startComparisonPercent(currentCents: 0, previousCents: 0), isNull);
      expect(
        startComparisonPercent(currentCents: 1000, previousCents: 0),
        isNull,
      );
      expect(
        startComparisonPercent(currentCents: 1000, previousCents: 1000),
        0,
      );
    });

    test('uses the absolute previous value as denominator', () {
      expect(
        startComparisonPercent(currentCents: 1200, previousCents: 1000),
        20,
      );
      expect(
        startComparisonPercent(currentCents: 395, previousCents: 1000),
        closeTo(-60.5, 0.0001),
      );
      expect(
        startComparisonPercent(currentCents: -500, previousCents: -1000),
        50,
      );
      expect(
        startComparisonPercent(currentCents: 0, previousCents: -1000),
        100,
      );
    });

    test('savings rate needs income and allows negative values', () {
      expect(
        startSavingsRatePercent(cashflowCents: 730, incomeCents: 10000),
        7.3,
      );
      expect(
        startSavingsRatePercent(cashflowCents: -5000, incomeCents: 10000),
        -50,
      );
      expect(startSavingsRatePercent(cashflowCents: 0, incomeCents: 0), isNull);
    });
  });

  group('selectStartCategoryRows', () {
    test('keeps top 6 plus budgeted rows outside top 6, sorted and capped', () {
      final List<Category> categories = <Category>[
        for (int i = 1; i <= 12; i++) _category('c$i', 'Kategorie $i'),
        _category('archived', 'Alt', archived: true),
      ];
      final Map<String, int> current = <String, int>{
        for (int i = 1; i <= 12; i++) 'c$i': (13 - i) * 1000,
      };
      final Map<String, int> budgets = <String, int>{
        'c1': 5000, // inside top 6, deduplicated
        'c7': 1000,
        'c8': 1000,
        'c9': 1000,
        'c10': 1000,
        'c11': 1000,
        'archived': 2000, // zero actual archived category included
      };
      final StartCategorySelection selection = selectStartCategoryRows(
        categories: categories,
        currentActuals: current,
        previousActuals: const <String, int>{},
        budgetAmounts: budgets,
      );
      expect(selection.rows, hasLength(10));
      expect(
        selection.rows.map((StartCategoryRow row) => row.category.id),
        <String>['c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7', 'c8', 'c9', 'c10'],
      );
      expect(selection.maxActualCents, 12000);
      expect(
        selection.rows.where((StartCategoryRow row) => row.category.id == 'c1'),
        hasLength(1),
      );
    });

    test('includes archived budgeted category with zero actual and budget', () {
      final StartCategorySelection selection = selectStartCategoryRows(
        categories: <Category>[
          _category('active', 'Aktiv'),
          _category('archived', 'Alt', archived: true),
        ],
        currentActuals: const <String, int>{'active': 1000},
        previousActuals: const <String, int>{},
        budgetAmounts: const <String, int>{'archived': 5000},
      );
      expect(selection.rows, hasLength(2));
      final StartCategoryRow archived = selection.rows.last;
      expect(archived.category.id, 'archived');
      expect(archived.actualCents, 0);
      expect(archived.budgetCents, 5000);
      expect(archived.percent, 0);
      expect(archived.relativeBarFraction(1000), 0);
    });

    test('sorts equal actuals by German category name', () {
      final StartCategorySelection selection = selectStartCategoryRows(
        categories: <Category>[
          _category('z', 'Zoo'),
          _category('a', 'Äpfel'),
          _category('m', 'Möhre'),
        ],
        currentActuals: const <String, int>{'z': 500, 'a': 500, 'm': 500},
        previousActuals: const <String, int>{},
        budgetAmounts: const <String, int>{},
      );
      expect(
        selection.rows.map((StartCategoryRow row) => row.category.name),
        <String>['Äpfel', 'Möhre', 'Zoo'],
      );
    });
  });

  test(
    'buildStartOverview computes account grid, net worth, phase and rows',
    () {
      const Account active = Account(
        id: 'a',
        name: 'Giro',
        type: AccountType.asset,
        icon: AccountIcon.bank,
        sortOrder: 0,
      );
      final Account archived = Account(
        id: 'b',
        name: 'Alt',
        type: AccountType.liability,
        icon: AccountIcon.card,
        sortOrder: 0,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      final Category food = _category('food', 'Lebensmittel');
      final StartOverview overview = buildStartOverview(
        accounts: <Account>[active, archived],
        balances: const <String, int>{'a': 10000, 'b': -3000},
        categories: <Category>[food],
        budgets: const <Budget>[
          Budget(
            id: 'budget',
            categoryId: 'food',
            amountCents: 5000,
            effectiveMonth: '2026-12',
          ),
        ],
        currentCategoryActuals: const <String, int>{'food': 6000},
        incomeCents: 12000,
        expenseCents: 14000,
        wealthDeltaCents: -2000,
        monthTransactionCount: 3,
        recentTransactions: const <Transaction>[
          Transaction(
            id: 'tx',
            type: TransactionType.expense,
            amountCents: 1000,
            occurredAt: '2026-12-10T10:00',
            accountId: 'a',
            title: 'Einkauf',
          ),
        ],
      );

      expect(overview.activeAccounts, hasLength(1));
      expect(overview.activeAccounts.single.account.id, 'a');
      expect(overview.netWorthCents, 7000);
      expect(overview.hasAccounts, isTrue);
      expect(overview.hasIncome, isTrue);
      expect(overview.cashflowCents, -2000);
      expect(overview.wealthDeltaCents, -2000);
      expect(overview.hasMonthTransactions, isTrue);
      expect(overview.categoryRows, hasLength(1));
      expect(overview.categoryRows.single.actualCents, 6000);
      expect(overview.categoryRows.single.isOverBudget, isTrue);
      expect(overview.categoryRows.single.percent, 120);
      expect(overview.recentTransactions, hasLength(1));
      expect(overview.allAccounts, hasLength(2));
    },
  );
}
