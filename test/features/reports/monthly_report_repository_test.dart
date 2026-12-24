import 'package:drift/drift.dart' show QueryRow, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction_statistics.dart';

import '../../helpers/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftTransactionRepository repo;
  late String account;
  late String target;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    repo = DriftTransactionRepository(db);
    account = (await fx.addAccount(id: 'a', name: 'Giro')).id;
    target = (await fx.addAccount(id: 'b', name: 'Spar', sortOrder: 1)).id;
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
    await fx.addCategory(id: 'rent', name: 'Wohnen');
  });

  tearDown(() => db.close());

  group('firstLedgerMonth', () {
    test(
      'returns null without active ledger entries and includes all types',
      () async {
        await fx.addTransaction(
          id: 'deleted',
          accountId: account,
          occurredAt: '2024-01-10T10:00',
          deletedAt: DateTime.utc(2024, 1, 11),
        );
        expect(await repo.firstLedgerMonth(), isNull);

        await fx.addTransaction(
          id: 'transfer',
          type: TransactionType.transfer,
          accountId: account,
          targetAccountId: target,
          occurredAt: '2025-02-03T10:00',
        );
        await fx.addTransaction(
          id: 'adjustment',
          type: TransactionType.adjustment,
          amountCents: 500,
          accountId: account,
          occurredAt: '2025-03-04T10:00',
        );
        expect(await repo.firstLedgerMonth(), '2025-02');
      },
    );
  });

  group('categoryMonthTotals', () {
    test(
      'groups gross expense and income incl uncategorized within month',
      () async {
        await fx.addTransaction(
          id: 'expense',
          accountId: account,
          categoryId: 'food',
          type: TransactionType.expense,
          amountCents: 4000,
          occurredAt: '2026-11-01T00:00',
        );
        await fx.addTransaction(
          id: 'refund',
          accountId: account,
          categoryId: 'food',
          type: TransactionType.income,
          amountCents: 1000,
          occurredAt: '2026-11-30T23:59',
        );
        await fx.addTransaction(
          id: 'zero-net',
          accountId: account,
          categoryId: 'rent',
          type: TransactionType.expense,
          amountCents: 2500,
          occurredAt: '2026-11-10T10:00',
        );
        await fx.addTransaction(
          id: 'zero-net-refund',
          accountId: account,
          categoryId: 'rent',
          type: TransactionType.income,
          amountCents: 2500,
          occurredAt: '2026-11-11T10:00',
        );
        await fx.addTransaction(
          id: 'uncategorized',
          accountId: account,
          type: TransactionType.expense,
          amountCents: 300,
          occurredAt: '2026-11-12T10:00',
        );
        await fx.addTransaction(
          id: 'uncategorized-income',
          accountId: account,
          type: TransactionType.income,
          amountCents: 100,
          occurredAt: '2026-11-13T10:00',
        );
        await fx.addTransaction(
          id: 'deleted',
          accountId: account,
          categoryId: 'food',
          type: TransactionType.expense,
          amountCents: 9999,
          occurredAt: '2026-11-14T10:00',
          deletedAt: DateTime.utc(2026, 11, 15),
        );
        await fx.addTransaction(
          id: 'transfer',
          accountId: account,
          targetAccountId: target,
          type: TransactionType.transfer,
          amountCents: 5000,
          occurredAt: '2026-11-15T10:00',
        );
        await fx.addTransaction(
          id: 'adjustment',
          accountId: account,
          type: TransactionType.adjustment,
          amountCents: 2000,
          occurredAt: '2026-11-16T10:00',
        );
        await fx.addTransaction(
          id: 'before',
          accountId: account,
          categoryId: 'food',
          type: TransactionType.expense,
          amountCents: 100,
          occurredAt: '2026-10-31T23:59',
        );
        await fx.addTransaction(
          id: 'after',
          accountId: account,
          categoryId: 'food',
          type: TransactionType.expense,
          amountCents: 100,
          occurredAt: '2026-12-01T00:00',
        );

        final Map<String?, CategoryMonthTotals> totals = await repo
            .categoryMonthTotals(month: '2026-11');
        expect(totals.keys.toSet(), <String?>{'food', 'rent', null});
        final CategoryMonthTotals food = totals['food']!;
        expect(food.expenseCents, 4000);
        expect(food.incomeCents, 1000);
        expect(food.netExpenseCents, 3000);
        final CategoryMonthTotals rent = totals['rent']!;
        expect(rent.expenseCents, 2500);
        expect(rent.incomeCents, 2500);
        expect(rent.netExpenseCents, 0);
        final CategoryMonthTotals uncategorized = totals[null]!;
        expect(uncategorized.expenseCents, 300);
        expect(uncategorized.incomeCents, 100);
        expect(uncategorized.netExpenseCents, 200);
      },
    );
  });

  group('monthlyCashflows', () {
    test('aggregates income minus expenses per month and excludes adjustments/transfers', () async {
      await fx.addTransaction(
        accountId: account,
        categoryId: 'food',
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-09-10T10:00',
      );
      await fx.addTransaction(
        accountId: account,
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 4000,
        occurredAt: '2026-09-11T10:00',
      );
      await fx.addTransaction(
        accountId: account,
        type: TransactionType.adjustment,
        amountCents: 5000,
        occurredAt: '2026-09-12T10:00',
      );
      await fx.addTransaction(
        accountId: account,
        type: TransactionType.transfer,
        targetAccountId: target,
        amountCents: 3000,
        occurredAt: '2026-09-13T10:00',
      );
      await fx.addTransaction(
        accountId: account,
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 2500,
        occurredAt: '2026-11-01T00:00',
      );
      await fx.addTransaction(
        accountId: account,
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 123,
        occurredAt: '2026-12-01T00:00',
      );

      expect(
        await repo.monthlyCashflows(fromMonth: '2026-09', toMonth: '2026-11'),
        <String, int>{'2026-09': 6000, '2026-11': -2500},
      );
    });
  });

  group('net worth snapshots', () {
    test('balances include archived accounts, liabilities, adjustments and neutral transfers', () async {
      final String archived = (await fx.addAccount(
        id: 'archived',
        name: 'Alt',
        type: AccountType.liability,
        archivedAt: DateTime.utc(2026, 1, 1),
      )).id;
      await fx.addTransaction(
        id: 'opening',
        accountId: account,
        type: TransactionType.adjustment,
        amountCents: 10000,
        occurredAt: '2026-01-01T00:00',
      );
      await fx.addTransaction(
        id: 'income',
        accountId: account,
        type: TransactionType.income,
        amountCents: 5000,
        occurredAt: '2026-01-15T10:00',
      );
      await fx.addTransaction(
        id: 'expense',
        accountId: account,
        type: TransactionType.expense,
        amountCents: 2000,
        occurredAt: '2026-02-10T10:00',
      );
      await fx.addTransaction(
        id: 'transfer',
        accountId: account,
        targetAccountId: archived,
        type: TransactionType.transfer,
        amountCents: 3000,
        occurredAt: '2026-02-11T10:00',
      );
      await fx.addTransaction(
        id: 'archived-expense',
        accountId: archived,
        type: TransactionType.expense,
        amountCents: 1000,
        occurredAt: '2026-03-05T10:00',
      );
      await fx.addTransaction(
        id: 'deleted',
        accountId: account,
        type: TransactionType.income,
        amountCents: 9999,
        occurredAt: '2026-02-20T10:00',
        deletedAt: DateTime.utc(2026, 2, 21),
      );

      expect(await repo.netWorthBefore(occurredBefore: '2026-01-01T00:00'), 0);
      expect(
        await repo.netWorthBefore(occurredBefore: '2026-02-01T00:00'),
        15000,
      );
      expect(
        await repo.netWorthBefore(occurredBefore: '2026-03-01T00:00'),
        13000,
      );
      expect(
        await repo.netWorthBefore(occurredBefore: '2026-04-01T00:00'),
        12000,
      );

      expect(
        await repo.netWorthMonthEnds(fromMonth: '2026-01', toMonth: '2026-03'),
        <String, int>{'2026-01': 15000, '2026-02': 13000, '2026-03': 12000},
      );
      expect(
        await repo.netWorthMonthEnds(fromMonth: '2026-02', toMonth: '2026-02'),
        <String, int>{'2026-02': 13000},
      );
    });

    test('month end snapshots keep negative net worth signed', () async {
      await fx.addTransaction(
        id: 'opening',
        accountId: account,
        type: TransactionType.adjustment,
        amountCents: -5000,
        occurredAt: '2026-01-01T00:00',
      );
      expect(
        await repo.netWorthBefore(occurredBefore: '2026-02-01T00:00'),
        -5000,
      );
      expect(
        await repo.netWorthMonthEnds(fromMonth: '2026-01', toMonth: '2026-02'),
        <String, int>{'2026-01': -5000, '2026-02': -5000},
      );
    });
  });

  group('topExpensesForMonth', () {
    test('orders amount, occurred_at, id descending and excludes other types/deleted', () async {
      await fx.addTransaction(
        id: 'a',
        accountId: account,
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 5000,
        occurredAt: '2026-11-10T10:00',
        title: 'Earlier',
      );
      await fx.addTransaction(
        id: 'b',
        accountId: account,
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 5000,
        occurredAt: '2026-11-11T10:00',
        title: 'Later',
      );
      await fx.addTransaction(
        id: 'c',
        accountId: account,
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 5000,
        occurredAt: '2026-11-11T10:00',
        title: 'Later higher id',
      );
      await fx.addTransaction(
        id: 'biggest',
        accountId: account,
        categoryId: 'rent',
        type: TransactionType.expense,
        amountCents: 12000,
        occurredAt: '2026-11-01T10:00',
        title: 'Rent',
      );
      await fx.addTransaction(
        id: 'income',
        accountId: account,
        type: TransactionType.income,
        amountCents: 50000,
        occurredAt: '2026-11-12T10:00',
      );
      await fx.addTransaction(
        id: 'transfer',
        accountId: account,
        targetAccountId: target,
        type: TransactionType.transfer,
        amountCents: 60000,
        occurredAt: '2026-11-12T10:00',
      );
      await fx.addTransaction(
        id: 'deleted',
        accountId: account,
        type: TransactionType.expense,
        amountCents: 70000,
        occurredAt: '2026-11-12T10:00',
        deletedAt: DateTime.utc(2026, 11, 13),
      );
      await fx.addTransaction(
        id: 'outside',
        accountId: account,
        type: TransactionType.expense,
        amountCents: 80000,
        occurredAt: '2026-10-31T23:59',
      );

      final List<Transaction> top = await repo.topExpensesForMonth(
        month: '2026-11',
      );
      expect(top.map((t) => t.id).toList(), <String>['biggest', 'c', 'b', 'a']);

      final List<Transaction> limited = await repo.topExpensesForMonth(
        month: '2026-11',
        limit: 2,
      );
      expect(limited.map((t) => t.id).toList(), <String>['biggest', 'c']);
    });
  });

  group('combined report queries', () {
    test(
      'monthlyActivityTotals combines totals and category breakdown',
      () async {
        await fx.addTransaction(
          id: 'income',
          accountId: account,
          categoryId: 'food',
          type: TransactionType.income,
          amountCents: 10000,
          occurredAt: '2026-11-02T10:00',
        );
        await fx.addTransaction(
          id: 'expense',
          accountId: account,
          categoryId: 'rent',
          type: TransactionType.expense,
          amountCents: 4000,
          occurredAt: '2026-11-03T10:00',
        );
        await fx.addTransaction(
          id: 'uncat',
          accountId: account,
          type: TransactionType.expense,
          amountCents: 300,
          occurredAt: '2026-11-04T10:00',
        );
        await fx.addTransaction(
          id: 'transfer',
          accountId: account,
          targetAccountId: target,
          type: TransactionType.transfer,
          amountCents: 2000,
          occurredAt: '2026-11-05T10:00',
        );
        await fx.addTransaction(
          id: 'adjustment',
          accountId: account,
          type: TransactionType.adjustment,
          amountCents: -500,
          occurredAt: '2026-11-06T10:00',
        );
        await fx.addTransaction(
          id: 'deleted',
          accountId: account,
          categoryId: 'food',
          type: TransactionType.expense,
          amountCents: 999,
          occurredAt: '2026-11-07T10:00',
          deletedAt: DateTime.utc(2026, 11, 8),
        );

        final MonthlyActivityTotals activity = await repo.monthlyActivityTotals(
          month: '2026-11',
        );
        expect(activity.totals.incomeCents, 10000);
        expect(activity.totals.expenseCents, 4300);
        expect(activity.totals.adjustmentCents, -500);
        expect(activity.totals.count, 5);
        expect(activity.totals.cashflowCents, 5700);
        expect(activity.categories['food']?.incomeCents, 10000);
        expect(activity.categories['food']?.expenseCents, 0);
        expect(activity.categories['rent']?.expenseCents, 4000);
        expect(activity.categories[null]?.expenseCents, 300);
        expect(activity.categories[null]?.incomeCents, 0);
      },
    );

    test(
      'ledgerMonthSeries returns closings and cashflows incl zero months',
      () async {
        await fx.addTransaction(
          accountId: account,
          type: TransactionType.adjustment,
          amountCents: 10000,
          occurredAt: '2026-09-01T00:00',
        );
        await fx.addTransaction(
          accountId: account,
          type: TransactionType.income,
          amountCents: 5000,
          occurredAt: '2026-10-05T10:00',
        );
        await fx.addTransaction(
          accountId: account,
          type: TransactionType.expense,
          amountCents: 2000,
          occurredAt: '2026-10-06T10:00',
        );
        await fx.addTransaction(
          accountId: account,
          type: TransactionType.adjustment,
          amountCents: 3000,
          occurredAt: '2026-11-01T00:00',
        );
        await fx.addTransaction(
          accountId: account,
          type: TransactionType.transfer,
          targetAccountId: target,
          amountCents: 4000,
          occurredAt: '2026-11-02T10:00',
        );

        final LedgerMonthSeries series = await repo.ledgerMonthSeries(
          fromMonth: '2026-10',
          toMonth: '2026-12',
        );
        expect(series.netWorthBeforeStartCents, 10000);
        expect(series.netWorthEnds, <String, int>{
          '2026-10': 13000,
          '2026-11': 16000,
          '2026-12': 16000,
        });
        expect(series.cashflows, <String, int>{
          '2026-10': 3000,
          '2026-11': 0,
          '2026-12': 0,
        });
      },
    );
  });

  test('rejects invalid months and month ranges', () async {
    await expectLater(
      repo.categoryMonthTotals(month: '2026-13'),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repo.monthlyCashflows(fromMonth: '2026-12', toMonth: '2026-11'),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repo.netWorthMonthEnds(fromMonth: '2026-12', toMonth: '2026-11'),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repo.topExpensesForMonth(month: 'bad'),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test(
    'report aggregate queries use occurred_at indexes without full scans',
    () async {
      Future<String> plan(String sql, List<Variable<Object>> variables) async {
        final List<QueryRow> rows = await db
            .customSelect('EXPLAIN QUERY PLAN $sql', variables: variables)
            .get();
        return rows
            .map((QueryRow row) => row.read<String>('detail'))
            .join('\n');
      }

      final String categories = await plan(
        'SELECT category_id, '
        "SUM(CASE WHEN type = 'expense' THEN amount_cents ELSE 0 END) AS expense_cents, "
        "SUM(CASE WHEN type = 'income' THEN amount_cents ELSE 0 END) AS income_cents "
        'FROM transactions INDEXED BY idx_tx_occurred '
        "WHERE deleted_at IS NULL AND type IN ('expense','income') "
        'AND occurred_at >= ? AND occurred_at < ? GROUP BY category_id',
        <Variable<Object>>[
          const Variable<String>('2026-11-01T00:00'),
          const Variable<String>('2026-12-01T00:00'),
        ],
      );
      expect(categories, contains('idx_tx_occurred'));
      expect(categories, isNot(contains('SCAN transactions')));

      final String cashflows = await plan(
        "SELECT substr(occurred_at, 1, 7) AS month, "
        "SUM(CASE WHEN type = 'income' THEN amount_cents ELSE -amount_cents END) AS cashflow_cents "
        'FROM transactions INDEXED BY idx_tx_occurred '
        "WHERE deleted_at IS NULL AND type IN ('expense','income') "
        'AND occurred_at >= ? AND occurred_at < ? GROUP BY substr(occurred_at, 1, 7)',
        <Variable<Object>>[
          const Variable<String>('2026-06-01T00:00'),
          const Variable<String>('2026-12-01T00:00'),
        ],
      );
      expect(cashflows, contains('idx_tx_occurred'));
      expect(cashflows, isNot(contains('SCAN transactions')));

      final String top = await plan(
        "SELECT t.* FROM transactions t INDEXED BY idx_tx_type_occurred "
        "WHERE t.deleted_at IS NULL AND t.type = 'expense' "
        'AND t.occurred_at >= ? AND t.occurred_at < ? '
        'ORDER BY t.amount_cents DESC, t.occurred_at DESC, t.id DESC LIMIT ?',
        <Variable<Object>>[
          const Variable<String>('2026-11-01T00:00'),
          const Variable<String>('2026-12-01T00:00'),
          const Variable<int>(5),
        ],
      );
      expect(top, contains('idx_tx_type_occurred'));
    },
  );
}
