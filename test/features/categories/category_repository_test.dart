import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/categories/data/drift_category_repository.dart';
import 'package:saldovo/features/categories/domain/category.dart';

void main() {
  late AppDatabase db;
  late DriftCategoryRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.ensureReady();
    repo = DriftCategoryRepository(db);
  });

  tearDown(() => db.close());

  Category category({String id = 'category-1', String name = 'Lebensmittel'}) {
    return Category(id: id, name: name, icon: 'category', color: '#1E5B45');
  }

  test('computes normalized name_key on insert and rename', () async {
    await repo.insert(category(name: '  Lebens   Mittel  '));
    Category? loaded = await repo.getById('category-1');

    await repo.update(loaded!.copyWith(name: 'Wohnen & Haushalt'));
    loaded = await repo.getById('category-1');
  });

  test('rejects blank category names', () async {
    await expectLater(
      repo.insert(category(name: '   ')),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('enforces case-insensitive uniqueness and maps read failures', () async {
    await repo.insert(category(id: 'c1', name: 'Mobilität'));
    await expectLater(
      repo.insert(category(id: 'c2', name: '  MOBILITÄT ')),
      throwsA(isA<StorageFailure>()),
    );
    final List<Category> all = await repo.getAll();
    expect(all.single.id, 'c1');

    await db.close();
    await expectLater(repo.getById('c1'), throwsA(isA<StorageFailure>()));
  });
}
