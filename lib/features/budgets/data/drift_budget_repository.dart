import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/time/wall_clock.dart';
import '../domain/budget.dart';
import '../domain/budget_repository.dart';
import 'budget_mapper.dart';

class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(this._db);

  final AppDatabase _db;

  @override
  Future<Budget?> effectiveForMonth({
    required String categoryId,
    required String month,
  }) async {
    final QueryRow? row = await _db
        .customSelect(
          'SELECT * FROM budgets WHERE category_id = ? '
          'AND deleted_at IS NULL AND effective_month <= ? '
          'ORDER BY effective_month DESC LIMIT 1',
          variables: <Variable<Object>>[
            Variable<String>(categoryId),
            Variable<String>(month),
          ],
        )
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    final String? deletedAtRaw = row.readNullable<String>('deleted_at');
    return Budget(
      id: row.read<String>('id'),
      categoryId: row.read<String>('category_id'),
      amountCents: row.read<int>('amount_cents'),
      effectiveMonth: row.read<String>('effective_month'),
      deletedAt: deletedAtRaw == null ? null : WallClock.parseUtc(deletedAtRaw),
    );
  }

  @override
  Future<List<Budget>> activeVersionsForCategory(String categoryId) async {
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
  }

  @override
  Future<void> insert(Budget budget) {
    return guardStorage(() async {
      await _db.into(_db.budgets).insert(budget.toCompanion());
    });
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
