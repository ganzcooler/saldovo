import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/recurring/domain/recurring_rule.dart';
import 'package:saldovo/features/recurring/domain/recurring_schedule.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';

void main() {
  group('nextRecurringDate', () {
    test('clamps anchor day to month length without drifting', () {
      expect(
        nextRecurringDate(
          '2026-01-31',
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          intervalMonths: 1,
        ),
        '2026-02-28',
      );
      expect(
        nextRecurringDate(
          '2026-02-28',
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          intervalMonths: 1,
        ),
        '2026-03-31',
      );
      expect(
        nextRecurringDate(
          '2028-01-31',
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          intervalMonths: 1,
        ),
        '2028-02-29',
      );
      expect(
        nextRecurringDate(
          '2027-02-28',
          startDate: '2024-02-29',
          anchorMonth: 2,
          anchorDay: 29,
          intervalMonths: 12,
        ),
        '2028-02-29',
      );
      expect(
        nextRecurringDate(
          '2026-11-30',
          startDate: '2026-11-30',
          anchorMonth: 11,
          anchorDay: 30,
          intervalMonths: 3,
        ),
        '2027-02-28',
      );
    });

    test('keeps candidates aligned to anchor month with intervals', () {
      expect(
        nextRecurringDate(
          '2026-02-15',
          startDate: '2026-02-15',
          anchorMonth: 2,
          anchorDay: 15,
          intervalMonths: 3,
        ),
        '2026-05-15',
      );
      expect(
        nextRecurringDate(
          '2026-05-15',
          startDate: '2026-02-15',
          anchorMonth: 2,
          anchorDay: 15,
          intervalMonths: 3,
        ),
        '2026-08-15',
      );
      expect(
        nextRecurringDate(
          '2026-11-15',
          startDate: '2026-02-15',
          anchorMonth: 2,
          anchorDay: 15,
          intervalMonths: 3,
        ),
        '2027-02-15',
      );
    });
  });

  group('recurring catch-up', () {
    late AppDatabase db;
    late DbFixture fx;
    late DriftRecurringRepository repo;
    late String accountId;
    late String categoryId;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.ensureReady();
      fx = DbFixture(db);
      repo = DriftRecurringRepository(db, DriftTransactionRepository(db));
      accountId = (await fx.addAccount(name: 'Girokonto')).id;
      categoryId = (await fx.addCategory(name: 'Wohnen')).id;
    });

    tearDown(() => db.close());

    Future<List<Transaction>> allTransactions() async {
      final rows = await db
          .customSelect(
            'SELECT t.* FROM transactions t ORDER BY occurred_at, id',
          )
          .get();
      return rows
          .map(
            (row) => Transaction(
              id: row.read<String>('id'),
              type: TransactionType.values.byName(row.read<String>('type')),
              amountCents: row.read<int>('amount_cents'),
              occurredAt: row.read<String>('occurred_at'),
              accountId: row.read<String>('account_id'),
              targetAccountId: row.readNullable<String>('target_account_id'),
              categoryId: row.readNullable<String>('category_id'),
              title: row.read<String>('title'),
              payee: row.readNullable<String>('payee'),
              note: row.readNullable<String>('note'),
              recurringRuleId: row.readNullable<String>('recurring_rule_id'),
              occurrenceDate: row.readNullable<String>('occurrence_date'),
              deletedAt: row.readNullable<String>('deleted_at') == null
                  ? null
                  : DateTime.parse(row.readNullable<String>('deleted_at')!),
            ),
          )
          .toList();
    }

    test(
      'creates all due occurrences chronologically and is idempotent',
      () async {
        final RecurringRule rule = await fx.addRecurringRule(
          id: 'rule-1',
          accountId: accountId,
          categoryId: categoryId,
          title: 'Miete',
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          nextDueDate: '2026-01-31',
        );

        expect(await repo.catchUpDue(today: '2026-04-30'), 4);
        final List<Transaction> transactions = await allTransactions();
        expect(transactions.map((tx) => tx.occurredAt).toList(), <String>[
          '2026-01-31T00:00',
          '2026-02-28T00:00',
          '2026-03-31T00:00',
          '2026-04-30T00:00',
        ]);
        expect(
          transactions.every(
            (tx) =>
                tx.recurringRuleId == rule.id &&
                tx.occurrenceDate != null &&
                tx.type == TransactionType.expense &&
                tx.title == 'Miete' &&
                tx.categoryId == categoryId &&
                tx.amountCents == 2500,
          ),
          isTrue,
        );
        final RecurringRule? updated = await repo.getById(rule.id);
        expect(updated?.nextDueDate, '2026-05-31');
        expect(updated?.lastHandledDate, '2026-04-30');

        final List<String> firstIds = transactions.map((tx) => tx.id).toList();
        expect(await repo.catchUpDue(today: '2026-04-30'), 0);
        expect((await allTransactions()).map((tx) => tx.id).toList(), firstIds);
      },
    );

    test(
      'skips existing tombstones, advances pointers and keeps uniqueness',
      () async {
        final RecurringRule rule = await fx.addRecurringRule(
          id: 'rule-1',
          accountId: accountId,
          categoryId: categoryId,
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          nextDueDate: '2026-01-31',
        );
        expect(await repo.catchUpDue(today: '2026-01-31'), 1);

        await fx.addTransaction(
          id: 'tombstone-feb',
          accountId: accountId,
          title: 'Miete',
          occurredAt: '2026-02-28T00:00',
          recurringRuleId: rule.id,
          occurrenceDate: '2026-02-28',
          deletedAt: DateTime.utc(2026, 2, 28),
        );
        await expectLater(
          fx.addTransaction(
            id: 'duplicate-feb',
            accountId: accountId,
            title: 'Miete',
            occurredAt: '2026-02-28T00:00',
            recurringRuleId: rule.id,
            occurrenceDate: '2026-02-28',
          ),
          throwsA(isA<SqliteException>()),
        );

        expect(await repo.catchUpDue(today: '2026-02-28'), 0);
        final RecurringRule? updated = await repo.getById(rule.id);
        expect(updated?.nextDueDate, '2026-03-31');
        expect(updated?.lastHandledDate, '2026-02-28');
        expect(
          (await allTransactions()).map((tx) => tx.occurrenceDate).toList(),
          <String>['2026-01-31', '2026-02-28'],
        );
      },
    );

    test(
      'stops at inclusive end_date and ignores paused or deleted rules',
      () async {
        final RecurringRule ended = await fx.addRecurringRule(
          id: 'rule-ended',
          accountId: accountId,
          categoryId: categoryId,
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          nextDueDate: '2026-01-31',
          endDate: '2026-02-28',
        );
        await fx.addRecurringRule(
          id: 'rule-paused',
          accountId: accountId,
          categoryId: categoryId,
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          nextDueDate: '2026-01-31',
          paused: true,
        );
        await fx.addRecurringRule(
          id: 'rule-deleted',
          accountId: accountId,
          categoryId: categoryId,
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          nextDueDate: '2026-01-31',
          deletedAt: DateTime.utc(2026, 1, 1),
        );

        expect(await repo.catchUpDue(today: '2026-05-31'), 2);
        final List<Transaction> transactions = await allTransactions();
        expect(transactions.map((tx) => tx.occurrenceDate).toList(), <String>[
          '2026-01-31',
          '2026-02-28',
        ]);
        final RecurringRule? updated = await repo.getById(ended.id);
        expect(updated?.nextDueDate, '2026-03-31');
        expect(updated?.lastHandledDate, '2026-02-28');
      },
    );

    test(
      'copies transfer fields and supports backward-compatible rule dates',
      () async {
        final String targetId = (await fx.addAccount(name: 'Sparkonto')).id;
        final RecurringRule rule = await fx.addRecurringRule(
          id: 'rule-transfer',
          type: TransactionType.transfer,
          accountId: accountId,
          targetAccountId: targetId,
          title: 'Sparrate',
          note: 'Notiz',
          startDate: '2026-12-01',
          anchorMonth: 12,
          anchorDay: 1,
          nextDueDate: '2026-12-01',
        );
        expect(await repo.catchUpDue(today: '2026-12-01'), 1);
        final Transaction tx = (await allTransactions()).single;
        expect(tx.type, TransactionType.transfer);
        expect(tx.targetAccountId, targetId);
        expect(tx.note, 'Notiz');
        expect(tx.occurredAt, '2026-12-01T00:00');
        final RecurringRule? updated = await repo.getById(rule.id);
        expect(updated?.nextDueDate, '2027-01-01');
      },
    );

    test('rejects new rules on archived source or target accounts', () async {
      final archived = await fx.addAccount(
        id: 'archived',
        name: 'Altkonto',
        sortOrder: 1,
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      RecurringRule rule(String id, {String? account, String? target}) {
        return RecurringRule(
          id: id,
          type: target == null
              ? TransactionType.expense
              : TransactionType.transfer,
          amountCents: 2500,
          accountId: account ?? accountId,
          targetAccountId: target,
          title: 'Miete',
          intervalMonths: 1,
          startDate: '2026-01-01',
          anchorMonth: 1,
          anchorDay: 1,
          nextDueDate: '2026-01-01',
          paused: false,
        );
      }

      await expectLater(
        repo.insert(rule('r1', account: archived.id)),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'accountArchived',
          ),
        ),
      );
      await expectLater(
        repo.insert(rule('r2', target: archived.id)),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'targetAccountArchived',
          ),
        ),
      );
      await expectLater(
        repo.insert(rule('r4'), now: DateTime(2026, 1, 1)),
        completes,
      );
      await expectLater(
        repo.update(
          rule('r4').copyWith(accountId: archived.id),
          now: DateTime(2026, 1, 1),
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'accountArchived',
          ),
        ),
      );
      await expectLater(
        repo.update(
          rule('r4', target: accountId).copyWith(targetAccountId: archived.id),
          now: DateTime(2026, 1, 1),
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure f) => f.field,
            'field',
            'targetAccountArchived',
          ),
        ),
      );
    });
  });
}
