import 'dart:async';

import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/categories/domain/category.dart';
import 'package:saldovo/features/categories/domain/category_repository.dart';

/// Test wrapper around a [CategoryRepository] with switchable failures.
class ControllableCategoryRepository implements CategoryRepository {
  ControllableCategoryRepository(this.delegate);

  final CategoryRepository delegate;
  bool failGetAll = false;
  bool failArchive = false;
  bool failRestore = false;
  Completer<void>? archiveGate;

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
  }) => delegate.create(name: name, icon: icon, color: color);

  @override
  Future<Category> updateDetails({
    required String id,
    required String name,
    required String icon,
    required String color,
  }) => delegate.updateDetails(id: id, name: name, icon: icon, color: color);

  @override
  Future<void> archive({
    required String id,
    required DateTime archivedAt,
  }) async {
    if (failArchive) {
      throw const StorageFailure();
    }
    final Completer<void>? gate = archiveGate;
    if (gate != null) {
      await gate.future;
    }
    await delegate.archive(id: id, archivedAt: archivedAt);
  }

  @override
  Future<void> restore({required String id}) {
    if (failRestore) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.restore(id: id);
  }
}
