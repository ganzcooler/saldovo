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

    test('catches up ten years without an artificial cap', () async {
      final RecurringRule rule = await fx.addRecurringRule(
        id: 'rule-long',
        accountId: accountId,
        categoryId: categoryId,
        title: 'Miete',
        startDate: '2026-01-31',
        anchorMonth: 1,
        anchorDay: 31,
        nextDueDate: '2026-01-31',
      );

      expect(await repo.catchUpDue(today: '2035-12-31'), 120);
      final List<Transaction> transactions = await allTransactions();
      final List<Transaction> generated = transactions
          .where((tx) => tx.recurringRuleId == rule.id)
          .toList();
      expect(generated, hasLength(120));
      expect(generated.first.occurredAt, '2026-01-31T00:00');
      expect(generated.last.occurredAt, '2035-12-31T00:00');
      final List<String> dates = generated
          .map((tx) => tx.occurrenceDate!)
          .toList();
      final List<String> sorted = List<String>.of(dates)..sort();
      expect(dates, orderedEquals(sorted));
      expect(dates.toSet(), hasLength(120));

      final RecurringRule? updated = await repo.getById(rule.id);
      expect(updated?.nextDueDate, '2036-01-31');
      expect(updated?.lastHandledDate, '2035-12-31');
    });

    test(
      'rolls back only the failed rule and retries it on the next catch-up',
      () async {
        await fx.addRecurringRule(
          id: 'rule-fail',
          accountId: accountId,
          categoryId: categoryId,
          title: 'Miete',
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          nextDueDate: '2026-01-31',
        );
        await fx.addRecurringRule(
          id: 'rule-ok',
          accountId: accountId,
          categoryId: categoryId,
          title: 'Internet',
          startDate: '2026-02-15',
          anchorMonth: 2,
          anchorDay: 15,
          nextDueDate: '2026-02-15',
        );
        await db.customStatement('''
CREATE TRIGGER fail_second_occurrence
BEFORE INSERT ON transactions
WHEN NEW.recurring_rule_id = 'rule-fail'
  AND NEW.occurrence_date = '2026-02-28'
BEGIN
  SELECT RAISE(ABORT, 'boom');
END
''');

        final outcome = await repo.catchUpDueWithOutcome(today: '2026-03-31');
        expect(outcome.createdCount, 2);
        expect(outcome.failedRuleCount, 1);
        expect(outcome.hasFailures, isTrue);

        final RecurringRule failed = (await repo.getById('rule-fail'))!;
        expect(failed.nextDueDate, '2026-01-31');
        expect(failed.lastHandledDate, isNull);
        expect(
          (await allTransactions()).where(
            (tx) => tx.recurringRuleId == 'rule-fail',
          ),
          isEmpty,
        );

        final RecurringRule healthy = (await repo.getById('rule-ok'))!;
        expect(healthy.nextDueDate, '2026-04-15');
        expect(healthy.lastHandledDate, '2026-03-15');
        expect(
          (await allTransactions())
              .where((tx) => tx.recurringRuleId == 'rule-ok')
              .map((tx) => tx.occurrenceDate)
              .toList(),
          <String>['2026-02-15', '2026-03-15'],
        );

        await db.customStatement('DROP TRIGGER fail_second_occurrence');
        expect(await repo.catchUpDue(today: '2026-03-31'), 3);
        expect(
          (await allTransactions())
              .where((tx) => tx.recurringRuleId == 'rule-fail')
              .map((tx) => tx.occurrenceDate)
              .toList(),
          <String>['2026-01-31', '2026-02-28', '2026-03-31'],
        );
        final retried = (await repo.getById('rule-fail'))!;
        expect(retried.nextDueDate, '2026-04-30');
        expect(retried.lastHandledDate, '2026-03-31');
      },
    );

    test('serializes parallel catch-up runs across instances', () async {
      await fx.addRecurringRule(
        id: 'rule-concurrent',
        accountId: accountId,
        categoryId: categoryId,
        startDate: '2026-12-24',
        anchorMonth: 12,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
      );
      final DriftRecurringRepository second = DriftRecurringRepository(
        db,
        DriftTransactionRepository(db),
      );

      final List<int> results = await Future.wait<int>(<Future<int>>[
        repo.catchUpDue(today: '2026-12-24'),
        second.catchUpDue(today: '2026-12-24'),
      ]);
      expect(results.fold<int>(0, (sum, value) => sum + value), 1);
      expect(
        (await allTransactions()).where(
          (tx) => tx.recurringRuleId == 'rule-concurrent',
        ),
        hasLength(1),
      );
      final RecurringRule updated = (await repo.getById('rule-concurrent'))!;
      expect(updated.nextDueDate, '2027-01-24');
      expect(updated.lastHandledDate, '2026-12-24');
    });

    test('generated bookings participate normally and tombstones survive edit '
        'and delete', () async {
      final RecurringRule rule = await fx.addRecurringRule(
        id: 'rule-edit',
        accountId: accountId,
        categoryId: categoryId,
        title: 'Miete',
        amountCents: 2500,
        startDate: '2026-01-31',
        anchorMonth: 1,
        anchorDay: 31,
        nextDueDate: '2026-01-31',
      );
      // A manual booking with identical values does not block catch-up.
      await fx.addTransaction(
        id: 'manual-dup',
        accountId: accountId,
        categoryId: categoryId,
        amountCents: 2500,
        occurredAt: '2026-01-31T12:00',
        title: 'Miete',
      );

      expect(await repo.catchUpDue(today: '2026-01-31'), 1);
      final Transaction generated = (await allTransactions()).firstWhere(
        (tx) => tx.recurringRuleId == rule.id,
      );
      expect(generated.occurredAt, '2026-01-31T00:00');
      expect(generated.occurrenceDate, '2026-01-31');

      final DriftTransactionRepository transactions =
          DriftTransactionRepository(db);
      await transactions.update(
        generated.copyWith(title: 'Miete geändert', amountCents: 3000),
        now: DateTime(2026, 2, 1, 12),
      );
      final Transaction edited = (await transactions.getById(generated.id))!;
      expect(edited.recurringRuleId, rule.id);
      expect(edited.occurrenceDate, '2026-01-31');
      expect((await repo.getById(rule.id))?.title, 'Miete');
      expect((await repo.getById(rule.id))?.amountCents, 2500);

      expect(await repo.catchUpDue(today: '2026-02-28'), 1);
      final Transaction february = (await allTransactions()).firstWhere(
        (tx) =>
            tx.recurringRuleId == rule.id && tx.occurrenceDate == '2026-02-28',
      );
      expect(february.title, 'Miete');
      expect(february.amountCents, 2500);
      expect(february.occurredAt, '2026-02-28T00:00');

      await transactions.softDelete(february.id, DateTime.utc(2026, 3, 1));
      expect(await transactions.getById(february.id), isNull);
      expect(await repo.catchUpDue(today: '2026-03-31'), 1);
      expect(
        (await allTransactions())
            .where((tx) => tx.recurringRuleId == rule.id)
            .map((tx) => tx.occurrenceDate)
            .toList(),
        <String>['2026-01-31', '2026-02-28', '2026-03-31'],
      );

      await transactions.restore(february.id);
      final Transaction restored = (await transactions.getById(february.id))!;
      expect(restored.recurringRuleId, rule.id);
      expect(restored.occurrenceDate, '2026-02-28');

      final page = await transactions.listPage(search: 'Miete');
      expect(page.items.any((tx) => tx.id == generated.id), isTrue);
      final totals = await transactions.periodTotals(
        fromDate: '2026-01-01',
        toDate: '2026-03-31',
      );
      expect(totals.expenseCents, 10500);
      expect(
        (await transactions.categoryNetExpenses(
          fromDate: '2026-01-01',
          toDate: '2026-03-31',
        ))[categoryId],
        10500,
      );
      final balances = await transactions.runningBalancesForPage(<String>[
        generated.id,
      ]);
      expect(balances.single.balanceCents, -3000);
    });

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
