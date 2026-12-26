import 'package:drift/drift.dart' show QueryRow, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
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
      repo.monthlyActivityTotals(month: '2026-13'),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repo.ledgerMonthSeries(fromMonth: '2026-12', toMonth: '2026-11'),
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

      final String activity = await plan(
        'SELECT category_id, '
        "COALESCE(SUM(CASE WHEN type = 'income' THEN amount_cents ELSE 0 END), 0) AS income_cents, "
        "COALESCE(SUM(CASE WHEN type = 'expense' THEN amount_cents ELSE 0 END), 0) AS expense_cents, "
        "COALESCE(SUM(CASE WHEN type = 'adjustment' THEN amount_cents ELSE 0 END), 0) AS adjustment_cents, "
        'COUNT(*) AS entry_count '
        'FROM transactions INDEXED BY idx_tx_occurred '
        'WHERE deleted_at IS NULL AND occurred_at >= ? AND occurred_at < ? '
        'GROUP BY category_id',
        <Variable<Object>>[
          const Variable<String>('2026-11-01T00:00'),
          const Variable<String>('2026-12-01T00:00'),
        ],
      );
      expect(activity, contains('idx_tx_occurred'));
      expect(activity, isNot(contains('SCAN transactions')));

      final String series = await plan(
        'SELECT substr(occurred_at, 1, 7) AS month, '
        "COALESCE(SUM(CASE WHEN type = 'expense' THEN -amount_cents "
        "WHEN type = 'transfer' THEN 0 ELSE amount_cents END), 0) AS delta_cents, "
        "COALESCE(SUM(CASE WHEN type = 'income' THEN amount_cents "
        "WHEN type = 'expense' THEN -amount_cents ELSE 0 END), 0) AS cashflow_cents "
        'FROM transactions INDEXED BY idx_tx_occurred '
        'WHERE deleted_at IS NULL AND occurred_at >= ? AND occurred_at < ? '
        'GROUP BY substr(occurred_at, 1, 7)',
        <Variable<Object>>[
          const Variable<String>('2025-12-01T00:00'),
          const Variable<String>('2026-12-01T00:00'),
        ],
      );
      expect(series, contains('idx_tx_occurred'));
      expect(series, isNot(contains('SCAN transactions')));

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
