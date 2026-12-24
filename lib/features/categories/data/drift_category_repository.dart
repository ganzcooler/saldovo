import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/name_key.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/time/wall_clock.dart';
import '../../recurring/domain/recurring_status.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';
import '../domain/category_validation.dart';
import 'mappers/category_mapper.dart';

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Category>> getAll() {
    return guardStorage(() async {
      final List<CategoryRow> rows =
          await (_db.select(_db.categories)
                ..orderBy(<OrderClauseGenerator<$CategoriesTable>>[
                  (Categories tbl) => OrderingTerm.asc(tbl.nameKey),
                ]))
              .get();
      return rows.map((CategoryRow row) => row.toDomain()).toList();
    });
  }

  @override
  Future<Category?> getById(String id) {
    return guardStorage(() async {
      final CategoryRow? row = await (_db.select(
        _db.categories,
      )..where((Categories tbl) => tbl.id.equals(id))).getSingleOrNull();
      return row?.toDomain();
    });
  }

  Future<CategoryRow?> _byId(String id) {
    return (_db.select(
      _db.categories,
    )..where((Categories tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  Future<bool> _nameTaken(String nameKey, {String? exceptId}) async {
    final CategoryRow? conflict =
        await (_db.select(_db.categories)
              ..where((Categories tbl) => tbl.nameKey.equals(nameKey))
              ..limit(1))
            .getSingleOrNull();
    return conflict != null && conflict.id != exceptId;
  }

  @override
  Future<void> insert(Category category) {
    return guardStorage(() async {
      final Category normalized = normalizeAndValidateCategory(category);
      await _db
          .into(_db.categories)
          .insert(
            normalized.toCompanion(nameKey: normalizeNameKey(normalized.name)),
          );
    });
  }

  @override
  Future<void> update(Category category) {
    return guardStorage(() async {
      final Category normalized = normalizeAndValidateCategory(category);
      await (_db.update(
        _db.categories,
      )..where((Categories tbl) => tbl.id.equals(normalized.id))).write(
        normalized.toCompanion(nameKey: normalizeNameKey(normalized.name)),
      );
    });
  }

  @override
  Future<Category> create({
    required String name,
    required String icon,
    required String color,
  }) {
    return guardStorage(
      () => _db.transaction(() async {
        final Category candidate = normalizeAndValidateCategory(
          Category(id: generateUuidV7(), name: name, icon: icon, color: color),
        );
        final String nameKey = normalizeNameKey(candidate.name);
        if (await _nameTaken(nameKey)) {
          throw const ValidationFailure(field: 'nameDuplicate');
        }
        await _db
            .into(_db.categories)
            .insert(candidate.toCompanion(nameKey: nameKey));
        return candidate;
      }),
    );
  }

  @override
  Future<Category> updateDetails({
    required String id,
    required String name,
    required String icon,
    required String color,
  }) {
    return guardStorage(
      () => _db.transaction(() async {
        final CategoryRow? existing = await _byId(id);
        if (existing == null) {
          throw const NotFoundFailure(resource: 'category');
        }
        final Category normalized = normalizeAndValidateCategory(
          existing.toDomain().copyWith(name: name, icon: icon, color: color),
        );
        final String nameKey = normalizeNameKey(normalized.name);
        if (await _nameTaken(nameKey, exceptId: id)) {
          throw const ValidationFailure(field: 'nameDuplicate');
        }
        await (_db.update(
          _db.categories,
        )..where((Categories tbl) => tbl.id.equals(id))).write(
          CategoriesCompanion(
            name: Value(normalized.name),
            nameKey: Value(nameKey),
            icon: Value(normalized.icon),
            color: Value(normalized.color),
          ),
        );
        return normalized;
      }),
    );
  }

  @override
  Future<void> archive({required String id, required DateTime archivedAt}) {
    return guardStorage(
      () => _db.transaction(() async {
        final CategoryRow? existing = await _byId(id);
        if (existing == null) {
          throw const NotFoundFailure(resource: 'category');
        }
        if (existing.archivedAt == null) {
          await (_db.update(
            _db.categories,
          )..where((Categories tbl) => tbl.id.equals(id))).write(
            CategoriesCompanion(
              archivedAt: Value(WallClock.formatUtc(archivedAt)),
            ),
          );
        }
        final List<RecurringRuleRow> activeRules = await (_db.select(
          _db.recurringRules,
        )..where((RecurringRules tbl) => tbl.deletedAt.isNull())).get();
        final List<String> affectedRuleIds = activeRules
            .where(
              (RecurringRuleRow rule) =>
                  rule.categoryId == id &&
                  isRecurringRuleActive(
                    nextDueDate: rule.nextDueDate,
                    endDate: rule.endDate,
                    paused: rule.paused,
                  ),
            )
            .map((RecurringRuleRow rule) => rule.id)
            .toList(growable: false);
        if (affectedRuleIds.isNotEmpty) {
          await (_db.update(_db.recurringRules)
                ..where((RecurringRules tbl) => tbl.id.isIn(affectedRuleIds)))
              .write(const RecurringRulesCompanion(paused: Value(true)));
        }
      }),
    );
  }

  @override
  Future<void> restore({required String id}) {
    return guardStorage(() async {
      final CategoryRow? existing = await _byId(id);
      if (existing == null) {
        throw const NotFoundFailure(resource: 'category');
      }
      if (existing.archivedAt == null) {
        return;
      }
      await (_db.update(_db.categories)
            ..where((Categories tbl) => tbl.id.equals(id)))
          .write(const CategoriesCompanion(archivedAt: Value<String?>(null)));
    });
  }
}
