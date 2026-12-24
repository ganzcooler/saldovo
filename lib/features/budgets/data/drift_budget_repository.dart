import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/time/wall_clock.dart';
import '../domain/budget.dart';
import '../domain/budget_repository.dart';
import 'mappers/budget_mapper.dart';

class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(this._db);

  final AppDatabase _db;

  @override
  Future<Budget?> effectiveForMonth({
    required String categoryId,
    required String month,
  }) {
    return guardStorage(() async {
      final BudgetRow? row =
          await (_db.select(_db.budgets)
                ..where(
                  (Budgets b) =>
                      b.categoryId.equals(categoryId) &
                      b.deletedAt.isNull() &
                      b.effectiveMonth.isSmallerOrEqualValue(month),
                )
                ..orderBy(<OrderClauseGenerator<$BudgetsTable>>[
                  (Budgets b) => OrderingTerm.desc(b.effectiveMonth),
                ])
                ..limit(1))
              .getSingleOrNull();
      return row?.toDomain();
    });
  }

  @override
  Future<List<Budget>> activeVersionsForCategory(String categoryId) {
    return guardStorage(() async {
      final List<BudgetRow> rows =
          await (_db.select(_db.budgets)
                ..where(
                  (Budgets b) =>
                      b.categoryId.equals(categoryId) & b.deletedAt.isNull(),
                )
                ..orderBy(<OrderClauseGenerator<$BudgetsTable>>[
                  (Budgets b) => OrderingTerm.desc(b.effectiveMonth),
                ]))
              .get();
      return rows.map((BudgetRow row) => row.toDomain()).toList();
    });
  }

  @override
  Future<void> insert(Budget budget) {
    return guardStorage(
      () => _db.transaction(() async {
        final CategoryRow? category =
            await (_db.select(_db.categories)
                  ..where((Categories c) => c.id.equals(budget.categoryId)))
                .getSingleOrNull();
        if (category != null && category.archivedAt != null) {
          final BudgetRow? activeBudget =
              await (_db.select(_db.budgets)
                    ..where(
                      (Budgets b) =>
                          b.categoryId.equals(budget.categoryId) &
                          b.deletedAt.isNull(),
                    )
                    ..limit(1))
                  .getSingleOrNull();
          if (activeBudget == null) {
            throw const ValidationFailure(field: 'categoryArchived');
          }
        }
        final BudgetRow? laterVersion =
            await (_db.select(_db.budgets)
                  ..where(
                    (Budgets b) =>
                        b.categoryId.equals(budget.categoryId) &
                        b.deletedAt.isNull() &
                        b.effectiveMonth.isBiggerThanValue(
                          budget.effectiveMonth,
                        ),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (laterVersion != null) {
          throw const ValidationFailure(field: 'effectiveMonth');
        }
        await _db.into(_db.budgets).insert(budget.toCompanion());
      }),
    );
  }

  @override
  Future<void> softDeleteVersions({
    required String categoryId,
    required DateTime deletedAt,
  }) {
    return guardStorage(() async {
      await (_db.update(_db.budgets)..where(
            (Budgets b) =>
                b.categoryId.equals(categoryId) & b.deletedAt.isNull(),
          ))
          .write(
            BudgetsCompanion(deletedAt: Value(WallClock.formatUtc(deletedAt))),
          );
    });
  }
}
