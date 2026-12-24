import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/time/wall_clock.dart';
import '../domain/budget.dart';
import '../domain/budget_repository.dart';
import 'mappers/budget_mapper.dart';

const String _netConsumptionSql =
    "CASE WHEN type = 'expense' THEN amount_cents ELSE -amount_cents END";
const String _consumptionPredicateSql =
    "deleted_at IS NULL AND type IN ('expense','income')";

String _placeholders(int count) => List<String>.filled(count, '?').join(', ');

({String start, String end}) _monthRange(String month) {
  final int year = int.parse(month.substring(0, 4));
  final int monthNumber = int.parse(month.substring(5, 7));
  final DateTime start = DateTime(year, monthNumber, 1);
  final DateTime next = DateTime(year, monthNumber + 1, 1);
  return (
    start: '${WallClock.formatDate(start)}T00:00',
    end: '${WallClock.formatDate(next)}T00:00',
  );
}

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
  Future<List<Budget>> effectiveBudgetsForMonth(String month) {
    return guardStorage(() async {
      if (!WallClock.isValidMonth(month)) {
        throw const ValidationFailure(field: 'month');
      }
      final List<BudgetRow> rows =
          await (_db.select(_db.budgets)
                ..where(
                  (Budgets b) =>
                      b.deletedAt.isNull() &
                      b.effectiveMonth.isSmallerOrEqualValue(month),
                )
                ..orderBy(<OrderClauseGenerator<$BudgetsTable>>[
                  (Budgets b) => OrderingTerm.asc(b.categoryId),
                  (Budgets b) => OrderingTerm.desc(b.effectiveMonth),
                ]))
              .get();
      final Map<String, Budget> latest = <String, Budget>{};
      for (final BudgetRow row in rows) {
        latest.putIfAbsent(row.categoryId, () => row.toDomain());
      }
      return latest.values.toList(growable: false);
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
  Future<int> consumptionForMonth({
    required String categoryId,
    required String month,
  }) {
    return guardStorage(() async {
      if (!WallClock.isValidMonth(month)) {
        throw const ValidationFailure(field: 'month');
      }
      final ({String start, String end}) range = _monthRange(month);
      final QueryRow row = await _db
          .customSelect(
            'SELECT COALESCE(SUM($_netConsumptionSql), 0) AS consumption_cents '
            'FROM transactions '
            'WHERE $_consumptionPredicateSql AND category_id = ? '
            'AND occurred_at >= ? AND occurred_at < ?',
            variables: <Variable<Object>>[
              Variable<String>(categoryId),
              Variable<String>(range.start),
              Variable<String>(range.end),
            ],
          )
          .getSingle();
      return row.read<int>('consumption_cents');
    });
  }

  @override
  Future<Map<String, int>> consumptionsForMonth({
    required String month,
    required Iterable<String> categoryIds,
  }) {
    return guardStorage(() async {
      if (!WallClock.isValidMonth(month)) {
        throw const ValidationFailure(field: 'month');
      }
      final List<String> ids = categoryIds.toSet().toList(growable: false);
      if (ids.isEmpty) {
        return const <String, int>{};
      }
      final ({String start, String end}) range = _monthRange(month);
      final List<QueryRow> rows = await _db
          .customSelect(
            'SELECT category_id, SUM($_netConsumptionSql) AS consumption_cents '
            'FROM transactions '
            'WHERE $_consumptionPredicateSql '
            'AND category_id IN (${_placeholders(ids.length)}) '
            'AND occurred_at >= ? AND occurred_at < ? '
            'GROUP BY category_id',
            variables: <Variable<Object>>[
              ...ids.map<Variable<Object>>((String id) => Variable<String>(id)),
              Variable<String>(range.start),
              Variable<String>(range.end),
            ],
          )
          .get();
      final Map<String, int> result = <String, int>{
        for (final String id in ids) id: 0,
      };
      for (final QueryRow row in rows) {
        result[row.read<String>('category_id')] = row.read<int>(
          'consumption_cents',
        );
      }
      return result;
    });
  }

  @override
  Future<void> insert(Budget budget) {
    return guardStorage(() async {
      _validateBudget(budget);
      await _db.transaction(() async {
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
      });
    });
  }

  @override
  Future<Budget> setCurrentAmount({
    required String categoryId,
    required int amountCents,
    required DateTime now,
  }) {
    return guardStorage(
      () => _db.transaction(() async {
        if (amountCents <= 0) {
          throw const ValidationFailure(field: 'amountCents');
        }
        final String month = WallClock.formatMonth(now);
        final CategoryRow? category = await (_db.select(
          _db.categories,
        )..where((Categories c) => c.id.equals(categoryId))).getSingleOrNull();
        if (category == null) {
          throw const NotFoundFailure(resource: 'category');
        }
        final BudgetRow? laterVersion =
            await (_db.select(_db.budgets)
                  ..where(
                    (Budgets b) =>
                        b.categoryId.equals(categoryId) &
                        b.deletedAt.isNull() &
                        b.effectiveMonth.isBiggerThanValue(month),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (laterVersion != null) {
          throw const ValidationFailure(field: 'effectiveMonth');
        }
        final BudgetRow? currentMonthVersion =
            await (_db.select(_db.budgets)
                  ..where(
                    (Budgets b) =>
                        b.categoryId.equals(categoryId) &
                        b.deletedAt.isNull() &
                        b.effectiveMonth.equals(month),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (currentMonthVersion != null) {
          await (_db.update(_db.budgets)
                ..where((Budgets b) => b.id.equals(currentMonthVersion.id)))
              .write(BudgetsCompanion(amountCents: Value(amountCents)));
          return currentMonthVersion.toDomain().copyWith(
            amountCents: amountCents,
          );
        }
        final BudgetRow? anyActiveVersion =
            await (_db.select(_db.budgets)
                  ..where(
                    (Budgets b) =>
                        b.categoryId.equals(categoryId) & b.deletedAt.isNull(),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (category.archivedAt != null && anyActiveVersion == null) {
          throw const ValidationFailure(field: 'categoryArchived');
        }
        final Budget budget = Budget(
          id: generateUuidV7(),
          categoryId: categoryId,
          amountCents: amountCents,
          effectiveMonth: month,
        );
        await _db.into(_db.budgets).insert(budget.toCompanion());
        return budget;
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

  void _validateBudget(Budget budget) {
    if (budget.amountCents <= 0) {
      throw const ValidationFailure(field: 'amountCents');
    }
    if (!WallClock.isValidMonth(budget.effectiveMonth)) {
      throw const ValidationFailure(field: 'effectiveMonth');
    }
  }
}
