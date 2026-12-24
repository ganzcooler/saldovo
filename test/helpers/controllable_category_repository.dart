import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/categories/domain/category.dart';
import 'package:saldovo/features/categories/domain/category_repository.dart';

/// Test wrapper around a [CategoryRepository] with switchable failures.
class ControllableCategoryRepository implements CategoryRepository {
  ControllableCategoryRepository(this.delegate);

  final CategoryRepository delegate;
  bool failGetAll = false;
  bool failCreate = false;
  bool failUpdateDetails = false;
  bool failArchive = false;
  bool failRestore = false;

  @override
  Future<List<Category>> getAll() {
    if (failGetAll) {
      return Future<List<Category>>.error(const StorageFailure());
    }
    return delegate.getAll();
  }

  @override
  Future<Category?> getById(String id) => delegate.getById(id);

  @override
  Future<void> insert(Category category) => delegate.insert(category);

  @override
  Future<void> update(Category category) => delegate.update(category);

  @override
  Future<Category> create({
    required String name,
    required String icon,
    required String color,
  }) {
    if (failCreate) {
      return Future<Category>.error(const StorageFailure());
    }
    return delegate.create(name: name, icon: icon, color: color);
  }

  @override
  Future<Category> updateDetails({
    required String id,
    required String name,
    required String icon,
    required String color,
  }) {
    if (failUpdateDetails) {
      return Future<Category>.error(const StorageFailure());
    }
    return delegate.updateDetails(id: id, name: name, icon: icon, color: color);
  }

  @override
  Future<void> archive({required String id, required DateTime archivedAt}) {
    if (failArchive) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.archive(id: id, archivedAt: archivedAt);
  }

  @override
  Future<void> restore({required String id}) {
    if (failRestore) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.restore(id: id);
  }
}
