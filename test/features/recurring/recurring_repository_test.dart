import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/recurring/domain/recurring_rule.dart';
import 'package:saldovo/features/recurring/domain/recurring_status.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftRecurringRepository repo;
  late String accountId;
  late String targetAccountId;
  late String categoryId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    repo = DriftRecurringRepository(db, DriftTransactionRepository(db));
    accountId = (await fx.addAccount(id: 'account-1', name: 'Giro')).id;
    targetAccountId = (await fx.addAccount(
      id: 'account-2',
      name: 'Sparkonto',
      sortOrder: 1,
    )).id;
    categoryId = (await fx.addCategory(id: 'category-1', name: 'Wohnen')).id;
  });

  tearDown(() => db.close());

  RecurringRule rule({
    String id = 'rule-1',
    TransactionType type = TransactionType.expense,
    int amountCents = 2500,
    String? account,
    String? target,
    String? category = 'category-1',
    String title = 'Miete',
    String? payee,
    int intervalMonths = 1,
    String startDate = '2026-12-24',
    int anchorMonth = 12,
    int anchorDay = 24,
    String? endDate,
    String nextDueDate = '2026-12-24',
    String? lastHandledDate,
    bool paused = false,
  }) {
    return RecurringRule(
      id: id,
      type: type,
      amountCents: amountCents,
      accountId: account ?? accountId,
      targetAccountId: target,
      categoryId: category,
      title: title,
      payee: payee,
      intervalMonths: intervalMonths,
      startDate: startDate,
      anchorMonth: anchorMonth,
      anchorDay: anchorDay,
      endDate: endDate,
      nextDueDate: nextDueDate,
      lastHandledDate: lastHandledDate,
      paused: paused,
    );
  }

  Future<List<String>> occurrences() async {
    final rows = await db
        .customSelect(
          'SELECT occurrence_date FROM transactions '
          'WHERE recurring_rule_id IS NOT NULL '
          'ORDER BY occurred_at, occurrence_date',
        )
        .get();
    return rows.map((row) => row.read<String>('occurrence_date')).toList();
  }

  final DateTime now = DateTime(2026, 12, 24, 12);

  group('insert and list', () {
    test('computes next_due_date from anchor, start_date and clamp', () async {
      await repo.insert(
        rule(
          id: 'rule-month-end',
          startDate: '2026-12-24',
          anchorMonth: 12,
          anchorDay: 31,
          intervalMonths: 2,
        ),
        now: now,
      );
      final RecurringRule inserted = (await repo.getById('rule-month-end'))!;
      expect(inserted.nextDueDate, '2026-12-31');
      expect(inserted.lastHandledDate, isNull);
      expect(inserted.paused, isFalse);
      expect(inserted.deletedAt, isNull);

      await repo.insert(
        rule(
          id: 'rule-before-start',
          startDate: '2026-12-24',
          anchorMonth: 12,
          anchorDay: 5,
        ),
        now: now,
      );
      expect(
        (await repo.getById('rule-before-start'))!.nextDueDate,
        '2027-01-05',
      );
    });

    test(
      'rejects past start_date, adjustment and archived references',
      () async {
        await expectLater(
          repo.insert(rule(startDate: '2026-12-23', anchorDay: 23), now: now),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure failure) => failure.field,
              'field',
              'startDate',
            ),
          ),
        );
        await expectLater(
          repo.insert(
            rule(
              type: TransactionType.adjustment,
              category: null,
              nextDueDate: '2026-12-24',
            ),
            now: now,
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure failure) => failure.field,
              'field',
              'type',
            ),
          ),
        );
        final String archivedCategory = (await fx.addCategory(
          id: 'category-archived',
          name: 'Alt',
          archivedAt: DateTime.utc(2026, 1, 1),
        )).id;
        await expectLater(
          repo.insert(rule(category: archivedCategory), now: now),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure failure) => failure.field,
              'field',
              'categoryArchived',
            ),
          ),
        );
      },
    );

    test(
      'transfer requires a distinct active target and no category/payee',
      () async {
        await expectLater(
          repo.insert(
            rule(
              type: TransactionType.transfer,
              target: accountId,
              category: null,
            ),
            now: now,
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (ValidationFailure failure) => failure.field,
              'field',
              'targetSameAsSource',
            ),
          ),
        );
        await expectLater(
          repo.insert(
            rule(type: TransactionType.transfer, category: 'category-1'),
            now: now,
          ),
          throwsA(isA<ValidationFailure>()),
        );
        await repo.insert(
          rule(
            id: 'rule-transfer',
            type: TransactionType.transfer,
            target: targetAccountId,
            category: null,
            title: 'Sparrate',
          ),
          now: now,
        );
        final RecurringRule inserted = (await repo.getById('rule-transfer'))!;
        expect(inserted.type, TransactionType.transfer);
        expect(inserted.targetAccountId, targetAccountId);
      },
    );

    test(
      'getAll omits soft-deleted rules and orders by next due date',
      () async {
        await fx.addRecurringRule(
          id: 'later',
          accountId: accountId,
          startDate: '2026-12-24',
          anchorMonth: 12,
          anchorDay: 24,
          nextDueDate: '2027-02-01',
        );
        await fx.addRecurringRule(
          id: 'earlier',
          accountId: accountId,
          startDate: '2026-12-24',
          anchorMonth: 12,
          anchorDay: 24,
          nextDueDate: '2027-01-01',
          paused: true,
        );
        await fx.addRecurringRule(
          id: 'deleted',
          accountId: accountId,
          startDate: '2026-12-24',
          anchorMonth: 12,
          anchorDay: 24,
          nextDueDate: '2026-12-25',
          deletedAt: DateTime.utc(2026, 12, 24),
        );

        final List<RecurringRule> rules = await repo.getAll();
        expect(rules.map((RecurringRule r) => r.id), <String>[
          'earlier',
          'later',
        ]);
      },
    );

    test(
      'an immediately ended rule is valid and keeps its next candidate',
      () async {
        await repo.insert(
          rule(
            id: 'rule-ended',
            startDate: '2026-12-24',
            anchorMonth: 12,
            anchorDay: 1,
            endDate: '2026-12-31',
          ),
          now: now,
        );
        final RecurringRule inserted = (await repo.getById('rule-ended'))!;
        expect(inserted.nextDueDate, '2027-01-01');
        expect(recurringRuleStatus(inserted), RecurringRuleStatus.ended);
      },
    );
  });

  group('update', () {
    test('content edits keep pointers and paused state', () async {
      await fx.addRecurringRule(
        id: 'rule-1',
        accountId: accountId,
        categoryId: categoryId,
        startDate: '2026-01-31',
        anchorMonth: 1,
        anchorDay: 31,
        nextDueDate: '2026-10-31',
        lastHandledDate: '2026-09-30',
        paused: true,
      );
      final RecurringRule existing = (await repo.getById('rule-1'))!;

      await repo.update(
        existing.copyWith(
          title: 'Neue Miete',
          amountCents: 30000,
          nextDueDate: '2030-01-01',
          lastHandledDate: '2030-01-01',
          paused: false,
        ),
        now: now,
      );
      final RecurringRule updated = (await repo.getById('rule-1'))!;
      expect(updated.title, 'Neue Miete');
      expect(updated.amountCents, 30000);
      expect(updated.nextDueDate, '2026-10-31');
      expect(updated.lastHandledDate, '2026-09-30');
      expect(updated.paused, isTrue);
    });

    test('schedule edits apply only to future occurrences', () async {
      await fx.addRecurringRule(
        id: 'rule-1',
        accountId: accountId,
        categoryId: categoryId,
        startDate: '2026-01-31',
        anchorMonth: 1,
        anchorDay: 31,
        nextDueDate: '2026-10-31',
        lastHandledDate: '2026-09-30',
      );
      final RecurringRule existing = (await repo.getById('rule-1'))!;

      await repo.update(
        existing.copyWith(intervalMonths: 2, anchorMonth: 1, anchorDay: 15),
        now: now,
      );
      final RecurringRule updated = (await repo.getById('rule-1'))!;
      expect(updated.nextDueDate, '2027-01-15');
      expect(updated.lastHandledDate, '2026-09-30');
    });

    test('rejects changing start_date and archived references', () async {
      await fx.addRecurringRule(
        id: 'rule-1',
        accountId: accountId,
        categoryId: categoryId,
        startDate: '2026-01-31',
        anchorMonth: 1,
        anchorDay: 31,
        nextDueDate: '2026-10-31',
      );
      final RecurringRule existing = (await repo.getById('rule-1'))!;

      await expectLater(
        repo.update(existing.copyWith(startDate: '2026-02-01'), now: now),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure failure) => failure.field,
            'field',
            'startDate',
          ),
        ),
      );

      await fx.addCategory(
        id: 'category-archived',
        name: 'Alt',
        archivedAt: DateTime.utc(2026, 12, 24),
      );
      await expectLater(
        repo.update(
          existing.copyWith(categoryId: 'category-archived'),
          now: now,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure failure) => failure.field,
            'field',
            'categoryArchived',
          ),
        ),
      );
    });

    test('editing end_date can revive an ended rule', () async {
      await fx.addRecurringRule(
        id: 'rule-ended',
        accountId: accountId,
        categoryId: categoryId,
        startDate: '2026-01-24',
        anchorMonth: 1,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
        endDate: '2026-11-30',
      );
      final RecurringRule existing = (await repo.getById('rule-ended'))!;
      expect(recurringRuleStatus(existing), RecurringRuleStatus.ended);

      await repo.update(existing.copyWith(endDate: '2027-01-31'), now: now);
      final RecurringRule revived = (await repo.getById('rule-ended'))!;
      expect(revived.nextDueDate, '2026-12-24');
      expect(recurringRuleStatus(revived), RecurringRuleStatus.active);

      await repo.catchUpDue(today: '2026-12-24');
      expect(await occurrences(), <String>['2026-12-24']);
    });
  });

  group('pause, resume, skip, delete', () {
    test('pause stops generation without catching up paused periods', () async {
      await fx.addRecurringRule(
        id: 'rule-1',
        accountId: accountId,
        categoryId: categoryId,
        startDate: '2026-09-24',
        anchorMonth: 9,
        anchorDay: 24,
        nextDueDate: '2026-10-24',
      );
      await repo.pause(id: 'rule-1');
      expect((await repo.getById('rule-1'))!.paused, isTrue);
      expect(await repo.catchUpDue(today: '2026-10-24'), 0);
      expect(await occurrences(), isEmpty);

      await repo.resume(id: 'rule-1', now: now);
      final RecurringRule resumed = (await repo.getById('rule-1'))!;
      expect(resumed.paused, isFalse);
      expect(resumed.nextDueDate, '2026-12-24');
      expect(resumed.lastHandledDate, isNull);

      expect(await repo.catchUpDue(today: '2026-12-24'), 1);
      expect(await occurrences(), <String>['2026-12-24']);
    });

    test('resume recalculates from today and last_handled_date', () async {
      await fx.addRecurringRule(
        id: 'rule-1',
        accountId: accountId,
        categoryId: categoryId,
        startDate: '2026-01-24',
        anchorMonth: 1,
        anchorDay: 24,
        nextDueDate: '2026-10-24',
        lastHandledDate: '2026-09-24',
        paused: true,
      );
      await repo.resume(id: 'rule-1', now: now);
      final RecurringRule resumed = (await repo.getById('rule-1'))!;
      expect(resumed.nextDueDate, '2026-12-24');
      expect(resumed.lastHandledDate, '2026-09-24');
      expect(resumed.paused, isFalse);

      expect(await repo.catchUpDue(today: '2026-12-24'), 1);
      expect(await occurrences(), <String>['2026-12-24']);
    });

    test(
      'skip advances pointers without undo and prevents regeneration',
      () async {
        await fx.addRecurringRule(
          id: 'rule-1',
          accountId: accountId,
          categoryId: categoryId,
          startDate: '2026-09-24',
          anchorMonth: 9,
          anchorDay: 24,
          nextDueDate: '2026-11-24',
        );
        await repo.skipNextOccurrence(id: 'rule-1');
        final RecurringRule skipped = (await repo.getById('rule-1'))!;
        expect(skipped.lastHandledDate, '2026-11-24');
        expect(skipped.nextDueDate, '2026-12-24');

        expect(await repo.catchUpDue(today: '2026-11-24'), 0);
        expect(await occurrences(), isEmpty);
        expect(await repo.catchUpDue(today: '2026-12-24'), 1);
        expect(await occurrences(), <String>['2026-12-24']);
      },
    );

    test('resume rejects archived references and ended rules', () async {
      final String archivedAccount = (await fx.addAccount(
        id: 'archived-account',
        name: 'Altkonto',
        sortOrder: 3,
        archivedAt: DateTime.utc(2026, 12, 1),
      )).id;
      final String archivedCategory = (await fx.addCategory(
        id: 'archived-category',
        name: 'Altkategorie',
        archivedAt: DateTime.utc(2026, 12, 1),
      )).id;
      await fx.addRecurringRule(
        id: 'r-account-archived',
        accountId: archivedAccount,
        categoryId: categoryId,
        startDate: '2026-01-24',
        anchorMonth: 1,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
        paused: true,
      );
      await fx.addRecurringRule(
        id: 'r-category-archived',
        accountId: accountId,
        categoryId: archivedCategory,
        startDate: '2026-01-24',
        anchorMonth: 1,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
        paused: true,
      );
      await fx.addRecurringRule(
        id: 'r-ended-paused',
        accountId: accountId,
        categoryId: categoryId,
        startDate: '2026-01-24',
        anchorMonth: 1,
        anchorDay: 24,
        nextDueDate: '2026-12-24',
        endDate: '2026-11-30',
        paused: true,
      );

      await expectLater(
        repo.resume(id: 'r-account-archived', now: now),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure failure) => failure.field,
            'field',
            'accountArchived',
          ),
        ),
      );
      await expectLater(
        repo.resume(id: 'r-category-archived', now: now),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure failure) => failure.field,
            'field',
            'categoryArchived',
          ),
        ),
      );
      await expectLater(
        repo.resume(id: 'r-ended-paused', now: now),
        throwsA(
          isA<ValidationFailure>().having(
            (ValidationFailure failure) => failure.field,
            'field',
            'state',
          ),
        ),
      );
      expect((await repo.getById('r-account-archived'))!.paused, isTrue);
      expect((await repo.getById('r-ended-paused'))!.paused, isTrue);
    });

    test('skip and pause are rejected for ended rules', () async {
      await fx.addRecurringRule(
        id: 'rule-ended',
        accountId: accountId,
        categoryId: categoryId,
        startDate: '2026-01-31',
        anchorMonth: 1,
        anchorDay: 31,
        nextDueDate: '2026-12-31',
        endDate: '2026-11-30',
      );
      await expectLater(
        repo.skipNextOccurrence(id: 'rule-ended'),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.pause(id: 'rule-ended'),
        throwsA(isA<ValidationFailure>()),
      );
      expect(await repo.catchUpDue(today: '2026-12-31'), 0);
      expect(await occurrences(), isEmpty);
    });

    test(
      'soft delete hides rule, keeps generated bookings and stops catch-up',
      () async {
        await fx.addRecurringRule(
          id: 'rule-1',
          accountId: accountId,
          categoryId: categoryId,
          startDate: '2026-12-24',
          anchorMonth: 12,
          anchorDay: 24,
          nextDueDate: '2026-12-24',
        );
        expect(await repo.catchUpDue(today: '2026-12-24'), 1);
        expect(await occurrences(), <String>['2026-12-24']);

        await repo.softDelete(
          id: 'rule-1',
          deletedAt: DateTime.utc(2026, 12, 24),
        );
        expect(await repo.getAll(), isEmpty);
        expect((await repo.getById('rule-1'))!.deletedAt, isNotNull);
        expect(await repo.catchUpDue(today: '2027-12-31'), 0);
        expect(await occurrences(), <String>['2026-12-24']);
        final rows = await db.select(db.transactions).get();
        expect(
          rows.where((row) => row.recurringRuleId == 'rule-1'),
          hasLength(1),
        );
      },
    );
  });
}
