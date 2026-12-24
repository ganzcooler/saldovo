import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/storage_guard.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';
import 'category_mapper.dart';

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Category>> getAll() async {
    final List<CategoryRow> rows =
        await (_db.select(_db.categories)
              ..orderBy(<OrderClauseGenerator<$CategoriesTable>>[
                (Categories tbl) => OrderingTerm.asc(tbl.nameKey),
              ]))
            .get();
    return rows.map((CategoryRow row) => row.toDomain()).toList();
  }

  @override
  Future<Category?> getById(String id) async {
    final CategoryRow? row = await (_db.select(
      _db.categories,
    )..where((Categories tbl) => tbl.id.equals(id))).getSingleOrNull();
    return row?.toDomain();
  }

  @override
  Future<void> insert(Category category) {
    return guardStorage(() async {
      await _db.into(_db.categories).insert(category.toCompanion());
    });
  }

  @override
  Future<void> update(Category category) {
    return guardStorage(() async {
      await (_db.update(_db.categories)
            ..where((Categories tbl) => tbl.id.equals(category.id)))
          .write(category.toCompanion());
    });
  }
}
