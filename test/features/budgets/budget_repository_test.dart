import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/budgets/data/drift_budget_repository.dart';
import 'package:saldovo/features/budgets/domain/budget.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';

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
}
