import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/budgets/data/drift_budget_repository.dart';
import 'package:saldovo/features/budgets/domain/budget.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../helpers/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DbFixture fx;
  late DriftBudgetRepository repo;
  late String categoryId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    fx = DbFixture(db);
    repo = DriftBudgetRepository(db);
    categoryId = (await fx.addCategory(name: 'Lebensmittel')).id;
  });

  tearDown(() => db.close());

  test(
    'resolves the latest active version with effective_month <= month',
    () async {
      await fx.addBudget(
        id: 'b-2026-10',
        categoryId: categoryId,
        amountCents: 30000,
        effectiveMonth: '2026-10',
      );
      await fx.addBudget(
        id: 'b-2026-12',
        categoryId: categoryId,
        amountCents: 50000,
        effectiveMonth: '2026-12',
      );
      await fx.addBudget(
        id: 'b-2026-12-deleted',
        categoryId: categoryId,
        amountCents: 99999,
        effectiveMonth: '2026-12',
        deletedAt: DateTime.utc(2026, 12, 15),
      );
      await fx.addBudget(
        id: 'b-2027-02',
        categoryId: categoryId,
        amountCents: 70000,
        effectiveMonth: '2027-02',
      );

      expect(
        await repo.effectiveForMonth(categoryId: categoryId, month: '2026-09'),
        isNull,
      );
      Budget? resolved = await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-10',
      );
      expect(resolved?.id, 'b-2026-10');
      expect(resolved?.amountCents, 30000);
      resolved = await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-11',
      );
      expect(resolved?.id, 'b-2026-10');
      resolved = await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-12',
      );
      expect(resolved?.id, 'b-2026-12');
      expect(resolved?.amountCents, 50000);
      resolved = await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2027-01',
      );
      expect(resolved?.id, 'b-2026-12');
      resolved = await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2027-02',
      );
      expect(resolved?.id, 'b-2027-02');
      expect(
        (await repo.activeVersionsForCategory(categoryId))
            .map((Budget b) => b.id)
            .toList(),
        <String>['b-2027-02', 'b-2026-12', 'b-2026-10'],
      );
    },
  );

  test(
    'soft delete removes all versions and allows recreating the same month',
    () async {
      await fx.addBudget(
        id: 'b1',
        categoryId: categoryId,
        effectiveMonth: '2026-12',
      );
      await fx.addBudget(
        id: 'b2',
        categoryId: categoryId,
        effectiveMonth: '2026-11',
      );
      await expectLater(
        fx.addBudget(
          id: 'duplicate',
          categoryId: categoryId,
          effectiveMonth: '2026-12',
        ),
        throwsA(isA<SqliteException>()),
      );
      await repo.softDeleteVersions(
        categoryId: categoryId,
        deletedAt: DateTime.utc(2026, 12, 20),
      );
      expect(await repo.activeVersionsForCategory(categoryId), isEmpty);
      expect(
        await repo.effectiveForMonth(categoryId: categoryId, month: '2026-12'),
        isNull,
      );
      await fx.addBudget(
        id: 'b3',
        categoryId: categoryId,
        amountCents: 42000,
        effectiveMonth: '2026-12',
      );
      expect(
        (await repo.effectiveForMonth(
          categoryId: categoryId,
          month: '2026-12',
        ))?.id,
        'b3',
      );
    },
  );

  test('rejects retroactive versions older than an active version', () async {
    await repo.insert(
      Budget(
        id: 'newer',
        categoryId: categoryId,
        amountCents: 50000,
        effectiveMonth: '2026-12',
      ),
    );
    await expectLater(
      repo.insert(
        Budget(
          id: 'older',
          categoryId: categoryId,
          amountCents: 40000,
          effectiveMonth: '2026-11',
        ),
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('archived categories keep existing budgets editable and deletable but '
      'cannot receive new budgets', () async {
    await fx.addBudget(
      id: 'existing',
      categoryId: categoryId,
      amountCents: 30000,
      effectiveMonth: '2026-11',
    );
    final DriftCategoryRepository categories = DriftCategoryRepository(db);
    await categories.archive(
      id: categoryId,
      archivedAt: DateTime.utc(2026, 12, 1),
    );

    // Editing the standing amount adds a version to the existing history.
    await repo.insert(
      Budget(
        id: 'edited',
        categoryId: categoryId,
        amountCents: 45000,
        effectiveMonth: '2026-12',
      ),
    );
    expect(
      (await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-12',
      ))?.id,
      'edited',
    );

    // Deleting the existing budget stays possible.
    await repo.softDeleteVersions(
      categoryId: categoryId,
      deletedAt: DateTime.utc(2026, 12, 10),
    );
    expect(await repo.activeVersionsForCategory(categoryId), isEmpty);

    // Creating a fresh budget for the archived category is rejected.
    await expectLater(
      repo.insert(
        Budget(
          id: 'new',
          categoryId: categoryId,
          amountCents: 20000,
          effectiveMonth: '2026-12',
        ),
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure f) => f.field,
          'field',
          'categoryArchived',
        ),
      ),
    );
    expect(await repo.activeVersionsForCategory(categoryId), isEmpty);

    // Restoring the category allows creating budgets again.
    await categories.restore(id: categoryId);
    await repo.insert(
      Budget(
        id: 'new-after-restore',
        categoryId: categoryId,
        amountCents: 20000,
        effectiveMonth: '2026-12',
      ),
    );
    expect(
      (await repo.activeVersionsForCategory(categoryId)).single.id,
      'new-after-restore',
    );
  });

  test('repository maps constraint violations to StorageFailure', () async {
    await expectLater(
      repo.insert(
        const Budget(
          id: 'bad',
          categoryId: 'missing',
          amountCents: 100,
          effectiveMonth: '2026-12',
        ),
      ),
      throwsA(isA<StorageFailure>()),
    );
  });

  test('effectiveBudgetsForMonth resolves one latest active version per '
      'category up to the month', () async {
    final String otherCategory = (await fx.addCategory(name: 'Wohnen')).id;
    await fx.addBudget(
      id: 'food-2026-10',
      categoryId: categoryId,
      amountCents: 30000,
      effectiveMonth: '2026-10',
    );
    await fx.addBudget(
      id: 'food-2026-12',
      categoryId: categoryId,
      amountCents: 50000,
      effectiveMonth: '2026-12',
    );
    await fx.addBudget(
      id: 'food-2027-01',
      categoryId: categoryId,
      amountCents: 70000,
      effectiveMonth: '2027-01',
    );
    await fx.addBudget(
      id: 'food-deleted',
      categoryId: categoryId,
      amountCents: 99999,
      effectiveMonth: '2026-12',
      deletedAt: DateTime.utc(2026, 12, 1),
    );
    await fx.addBudget(
      id: 'home-2026-11',
      categoryId: otherCategory,
      amountCents: 80000,
      effectiveMonth: '2026-11',
    );
    await fx.addBudget(
      id: 'home-2027-02',
      categoryId: otherCategory,
      amountCents: 90000,
      effectiveMonth: '2027-02',
    );

    Future<Map<String, int>> amountsFor(String month) async {
      final List<Budget> budgets = await repo.effectiveBudgetsForMonth(month);
      return <String, int>{
        for (final Budget budget in budgets)
          budget.categoryId: budget.amountCents,
      };
    }

    expect(await amountsFor('2026-09'), isEmpty);
    expect(await amountsFor('2026-10'), <String, int>{categoryId: 30000});
    expect(await amountsFor('2026-11'), <String, int>{
      categoryId: 30000,
      otherCategory: 80000,
    });
    expect(await amountsFor('2026-12'), <String, int>{
      categoryId: 50000,
      otherCategory: 80000,
    });
    expect(await amountsFor('2027-01'), <String, int>{
      categoryId: 70000,
      otherCategory: 80000,
    });
    await expectLater(
      repo.effectiveBudgetsForMonth('2026-1'),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('consumption is net expenses minus income and excludes transfers, '
      'adjustments, deleted and uncategorized bookings', () async {
    final String accountA = (await fx.addAccount(name: 'Giro')).id;
    final String accountB = (await fx.addAccount(name: 'Spar')).id;
    final String otherCategory = (await fx.addCategory(name: 'Wohnen')).id;

    // Included: same category in December, boundary days.
    await fx.addTransaction(
      accountId: accountA,
      categoryId: categoryId,
      amountCents: 12000,
      occurredAt: '2026-12-01T00:00',
    );
    await fx.addTransaction(
      accountId: accountA,
      categoryId: categoryId,
      amountCents: 3000,
      occurredAt: '2026-12-31T23:59',
    );
    await fx.addTransaction(
      accountId: accountA,
      categoryId: categoryId,
      type: TransactionType.income,
      amountCents: 2000,
      occurredAt: '2026-12-15T12:00',
    );

    // Excluded: wrong month, wrong category, deleted, uncategorized.
    await fx.addTransaction(
      accountId: accountA,
      categoryId: categoryId,
      amountCents: 9000,
      occurredAt: '2026-11-30T23:59',
    );
    await fx.addTransaction(
      accountId: accountA,
      categoryId: categoryId,
      amountCents: 9000,
      occurredAt: '2027-01-01T00:00',
    );
    await fx.addTransaction(
      accountId: accountA,
      categoryId: otherCategory,
      amountCents: 8000,
      occurredAt: '2026-12-05T10:00',
    );
    await fx.addTransaction(
      accountId: accountA,
      categoryId: categoryId,
      amountCents: 9000,
      occurredAt: '2026-12-06T10:00',
      deletedAt: DateTime.utc(2026, 12, 7),
    );
    await fx.addTransaction(
      accountId: accountA,
      amountCents: 4000,
      occurredAt: '2026-12-08T10:00',
    );
    await fx.addTransaction(
      accountId: accountA,
      targetAccountId: accountB,
      type: TransactionType.transfer,
      amountCents: 7000,
      occurredAt: '2026-12-09T10:00',
    );
    await fx.addTransaction(
      accountId: accountA,
      type: TransactionType.adjustment,
      amountCents: 5000,
      occurredAt: '2026-12-10T10:00',
    );
    await fx.addTransaction(
      accountId: accountA,
      type: TransactionType.adjustment,
      amountCents: -5000,
      occurredAt: '2026-12-11T10:00',
    );

    expect(
      await repo.consumptionForMonth(categoryId: categoryId, month: '2026-12'),
      13000,
    );
    expect(
      await repo.consumptionForMonth(categoryId: categoryId, month: '2026-11'),
      9000,
    );
    expect(
      await repo.consumptionForMonth(categoryId: categoryId, month: '2026-10'),
      0,
    );

    // Income above expenses yields negative consumption.
    await fx.addTransaction(
      accountId: accountA,
      categoryId: otherCategory,
      type: TransactionType.income,
      amountCents: 9000,
      occurredAt: '2026-12-20T10:00',
    );
    expect(
      await repo.consumptionForMonth(
        categoryId: otherCategory,
        month: '2026-12',
      ),
      -1000,
    );

    final Map<String, int> all = await repo.consumptionsForMonth(
      month: '2026-12',
      categoryIds: <String>[categoryId, otherCategory, 'missing-category'],
    );
    expect(all, <String, int>{
      categoryId: 13000,
      otherCategory: -1000,
      'missing-category': 0,
    });
    expect(
      await repo.consumptionsForMonth(
        month: '2026-12',
        categoryIds: const <String>[],
      ),
      isEmpty,
    );
    await expectLater(
      repo.consumptionForMonth(categoryId: categoryId, month: 'bad'),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('imported and recurring bookings change consumption but never the '
      'standing budget amount or versions', () async {
    final String accountId = (await fx.addAccount(name: 'Giro')).id;
    await fx.addBudget(
      id: 'budget',
      categoryId: categoryId,
      amountCents: 50000,
      effectiveMonth: '2026-12',
    );
    final String batchId = (await fx.addImportBatch(
      id: 'batch',
      accountId: accountId,
    )).id;
    final String ruleId = (await fx.addRecurringRule(
      id: 'rule',
      accountId: accountId,
      categoryId: categoryId,
      startDate: '2026-12-01',
      anchorMonth: 12,
      anchorDay: 1,
      nextDueDate: '2026-12-01',
    )).id;
    await fx.addTransaction(
      accountId: accountId,
      categoryId: categoryId,
      amountCents: 12000,
      occurredAt: '2026-12-02T09:00',
      importBatchId: batchId,
      importHash: 'a' * 64,
      importOccurrence: 0,
    );
    await fx.addTransaction(
      accountId: accountId,
      categoryId: categoryId,
      amountCents: 8000,
      occurredAt: '2026-12-03T09:00',
      recurringRuleId: ruleId,
      occurrenceDate: '2026-12-03',
    );
    expect(
      await repo.consumptionForMonth(categoryId: categoryId, month: '2026-12'),
      20000,
    );
    final List<Budget> versions = await repo.activeVersionsForCategory(
      categoryId,
    );
    expect(versions, hasLength(1));
    expect(versions.single.id, 'budget');
    expect(versions.single.amountCents, 50000);
    expect(LogicalBackupTables.names, contains('budgets'));
  });

  test('setCurrentAmount updates the current month version and appends new '
      'versions without changing past months', () async {
    final DateTime october = DateTime(2026, 10, 5, 12);
    final DateTime december = DateTime(2026, 12, 10, 12);
    final DateTime january = DateTime(2027, 1, 3, 12);

    final Budget initial = await repo.setCurrentAmount(
      categoryId: categoryId,
      amountCents: 30000,
      now: october,
    );
    expect(initial.effectiveMonth, '2026-10');
    expect(initial.id, isNotEmpty);

    // A change in a later month appends a version and leaves October intact.
    final Budget decemberBudget = await repo.setCurrentAmount(
      categoryId: categoryId,
      amountCents: 50000,
      now: december,
    );
    expect(decemberBudget.effectiveMonth, '2026-12');
    expect(decemberBudget.id, isNot(initial.id));
    expect(
      (await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-10',
      ))?.amountCents,
      30000,
    );
    expect(
      (await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-11',
      ))?.amountCents,
      30000,
    );
    expect(
      (await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-12',
      ))?.amountCents,
      50000,
    );

    // A second change in the same month updates that version in place.
    final Budget decemberUpdated = await repo.setCurrentAmount(
      categoryId: categoryId,
      amountCents: 55000,
      now: DateTime(2026, 12, 20, 8),
    );
    expect(decemberUpdated.id, decemberBudget.id);
    expect(decemberUpdated.effectiveMonth, '2026-12');
    expect(decemberUpdated.amountCents, 55000);
    expect(await repo.activeVersionsForCategory(categoryId), hasLength(2));
    expect(
      (await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-12',
      ))?.amountCents,
      55000,
    );

    // January creates another version; past reports stay stable.
    final Budget januaryBudget = await repo.setCurrentAmount(
      categoryId: categoryId,
      amountCents: 60000,
      now: january,
    );
    expect(januaryBudget.effectiveMonth, '2027-01');
    expect(januaryBudget.id, isNot(decemberUpdated.id));
    expect(await repo.activeVersionsForCategory(categoryId), hasLength(3));
    expect(
      (await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-12',
      ))?.amountCents,
      55000,
    );
  });

  test('setCurrentAmount validates amount and category', () async {
    await expectLater(
      repo.setCurrentAmount(
        categoryId: categoryId,
        amountCents: 0,
        now: DateTime(2026, 12, 10),
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure f) => f.field,
          'field',
          'amountCents',
        ),
      ),
    );
    await expectLater(
      repo.setCurrentAmount(
        categoryId: categoryId,
        amountCents: -100,
        now: DateTime(2026, 12, 10),
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repo.setCurrentAmount(
        categoryId: 'missing',
        amountCents: 1000,
        now: DateTime(2026, 12, 10),
      ),
      throwsA(isA<NotFoundFailure>()),
    );
    expect(await repo.activeVersionsForCategory(categoryId), isEmpty);
  });

  test('setCurrentAmount enforces archived category rules', () async {
    final DriftCategoryRepository categories = DriftCategoryRepository(db);
    await categories.archive(
      id: categoryId,
      archivedAt: DateTime.utc(2026, 11, 1),
    );
    await expectLater(
      repo.setCurrentAmount(
        categoryId: categoryId,
        amountCents: 40000,
        now: DateTime(2026, 12, 5),
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure f) => f.field,
          'field',
          'categoryArchived',
        ),
      ),
    );

    // Existing historical budget keeps the category editable when archived.
    await fx.addBudget(
      id: 'legacy',
      categoryId: categoryId,
      amountCents: 30000,
      effectiveMonth: '2026-11',
    );
    final Budget edited = await repo.setCurrentAmount(
      categoryId: categoryId,
      amountCents: 45000,
      now: DateTime(2026, 12, 5),
    );
    expect(edited.effectiveMonth, '2026-12');
    expect(edited.amountCents, 45000);
    expect(
      (await repo.effectiveForMonth(
        categoryId: categoryId,
        month: '2026-11',
      ))?.amountCents,
      30000,
    );
  });

  test(
    'setCurrentAmount after soft delete recreates a fresh history',
    () async {
      final Budget first = await repo.setCurrentAmount(
        categoryId: categoryId,
        amountCents: 40000,
        now: DateTime(2026, 12, 5),
      );
      await repo.softDeleteVersions(
        categoryId: categoryId,
        deletedAt: DateTime.utc(2026, 12, 10),
      );
      expect(await repo.effectiveBudgetsForMonth('2026-12'), isEmpty);

      final Budget recreated = await repo.setCurrentAmount(
        categoryId: categoryId,
        amountCents: 48000,
        now: DateTime(2026, 12, 20),
      );
      expect(recreated.id, isNot(first.id));
      expect(recreated.effectiveMonth, '2026-12');
      expect(
        (await repo.effectiveForMonth(
          categoryId: categoryId,
          month: '2026-12',
        ))?.amountCents,
        48000,
      );
      expect(await repo.activeVersionsForCategory(categoryId), hasLength(1));
      final List<BudgetRow> rows = await db.select(db.budgets).get();
      expect(rows, hasLength(2));
      expect(
        rows.where((BudgetRow row) => row.deletedAt != null),
        hasLength(1),
      );
    },
  );

  test('setCurrentAmount rejects future versions already in history', () async {
    await fx.addBudget(
      id: 'future',
      categoryId: categoryId,
      amountCents: 70000,
      effectiveMonth: '2027-02',
    );
    await expectLater(
      repo.setCurrentAmount(
        categoryId: categoryId,
        amountCents: 40000,
        now: DateTime(2026, 12, 5),
      ),
      throwsA(
        isA<ValidationFailure>().having(
          (ValidationFailure f) => f.field,
          'field',
          'effectiveMonth',
        ),
      ),
    );
  });
}
