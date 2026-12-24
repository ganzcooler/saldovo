import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/name_key.dart';
import '../../../core/errors/storage_guard.dart';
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
}
