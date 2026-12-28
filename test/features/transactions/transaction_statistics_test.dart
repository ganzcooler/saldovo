import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/domain/transaction_repository.dart';

import '../../helpers/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftTransactionRepository repository;
  late String account;
  late String target;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    repository = DriftTransactionRepository(db);
    account = (await fx.addAccount(id: 'a', name: 'Giro')).id;
    target = (await fx.addAccount(id: 'b', name: 'Spar', sortOrder: 1)).id;
    await fx.addCategory(id: 'food', name: 'Lebensmittel');
    await fx.addCategory(id: 'rent', name: 'Wohnen');
  });

  tearDown(() => db.close());

  test(
    'periodTotals aggregates active bookings and excludes deleted',
    () async {
      await fx.addTransaction(
        id: 'income',
        accountId: account,
        type: TransactionType.income,
        amountCents: 10000,
        occurredAt: '2026-12-01T00:00',
      );
      await fx.addTransaction(
        id: 'expense',
        accountId: account,
        type: TransactionType.expense,
        amountCents: 2500,
        occurredAt: '2026-12-24T23:59',
      );
      await fx.addTransaction(
        id: 'adjustment',
        accountId: account,
        type: TransactionType.adjustment,
        amountCents: -500,
        occurredAt: '2026-12-10T12:00',
      );
      await fx.addTransaction(
        id: 'transfer',
        accountId: account,
        targetAccountId: target,
        type: TransactionType.transfer,
        amountCents: 3000,
        occurredAt: '2026-12-11T12:00',
      );
      await fx.addTransaction(
        id: 'deleted',
        accountId: account,
        type: TransactionType.expense,
        amountCents: 9999,
        occurredAt: '2026-12-12T12:00',
        deletedAt: DateTime.utc(2026, 12, 13),
      );
      await fx.addTransaction(
        id: 'outside-before',
        accountId: account,
        type: TransactionType.income,
        amountCents: 1,
        occurredAt: '2026-11-30T23:59',
      );
      await fx.addTransaction(
        id: 'outside-after',
        accountId: account,
        type: TransactionType.income,
        amountCents: 1,
        occurredAt: '2026-12-25T00:00',
      );

      final TransactionPeriodTotals totals = await repository.periodTotals(
        fromDate: '2026-12-01',
        toDate: '2026-12-24',
      );
      expect(totals.incomeCents, 10000);
      expect(totals.expenseCents, 2500);
      expect(totals.adjustmentCents, -500);
      expect(totals.count, 4);
      expect(totals.cashflowCents, 7500);
      expect(totals.wealthDeltaCents, 7000);
    },
  );

  test(
    'categoryNetExpenses is net, grouped and excludes non-categories',
    () async {
      await fx.addTransaction(
        accountId: account,
        categoryId: 'food',
        type: TransactionType.expense,
        amountCents: 4000,
        occurredAt: '2026-12-02T10:00',
      );
      await fx.addTransaction(
        accountId: account,
        categoryId: 'food',
        type: TransactionType.income,
        amountCents: 1000,
        occurredAt: '2026-12-03T10:00',
      );
      await fx.addTransaction(
        accountId: account,
        categoryId: 'rent',
        type: TransactionType.expense,
        amountCents: 5000,
        occurredAt: '2026-12-04T10:00',
      );
      await fx.addTransaction(
        accountId: account,
        categoryId: 'rent',
        type: TransactionType.expense,
        amountCents: 7000,
        occurredAt: '2026-12-05T10:00',
        deletedAt: DateTime.utc(2026, 12, 6),
      );
      await fx.addTransaction(
        accountId: account,
        type: TransactionType.expense,
        amountCents: 300,
        occurredAt: '2026-12-06T10:00',
      );
      await fx.addTransaction(
        accountId: account,
        type: TransactionType.adjustment,
        amountCents: 2000,
        occurredAt: '2026-12-07T10:00',
      );
      await fx.addTransaction(
        accountId: account,
        categoryId: 'rent',
        type: TransactionType.expense,
        amountCents: 900,
        occurredAt: '2026-11-30T23:59',
      );

      final Map<String, int> result = await repository.categoryNetExpenses(
        fromDate: '2026-12-01',
        toDate: '2026-12-31',
      );
      expect(result, <String, int>{'food': 3000, 'rent': 5000});
    },
  );

  test('aggregate queries use the occurred_at index', () async {
    final List<QueryRow> plan = await db
        .customSelect(
          'EXPLAIN QUERY PLAN '
          'SELECT category_id, SUM(CASE WHEN type = \'expense\' '
          'THEN amount_cents ELSE -amount_cents END) AS net_cents '
          'FROM transactions INDEXED BY idx_tx_occurred '
          'WHERE deleted_at IS NULL AND type IN (\'expense\', \'income\') '
          'AND category_id IS NOT NULL '
          'AND occurred_at >= ? AND occurred_at <= ? GROUP BY category_id',
          variables: <Variable<Object>>[
            const Variable<String>('2026-12-01T00:00'),
            const Variable<String>('2026-12-24T23:59'),
          ],
        )
        .get();
    final String joined = plan
        .map((QueryRow row) => row.read<String>('detail'))
        .join('\n');
    expect(joined, contains('idx_tx_occurred'));
    expect(joined, isNot(contains('SCAN transactions')));
  });
}
