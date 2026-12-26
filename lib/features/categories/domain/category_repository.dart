import 'category.dart';

abstract interface class CategoryRepository {
  Future<List<Category>> getAll();

  Future<Category?> getById(String id);

  Future<void> insert(Category category);

  Future<void> update(Category category);

  /// Creates a custom category with a new UUIDv7. Rejects names that collide
  /// case-insensitively with active or archived categories.
  Future<Category> create({
    required String name,
    required String icon,
    required String color,
  });

  /// Updates name, icon and colour while keeping archive state and all
  /// booking/budget references intact. Enforces uniqueness across all
  /// categories including archived ones.
  Future<Category> updateDetails({
    required String id,
    required String name,
    required String icon,
    required String color,
  });

  /// Archives a category without deleting bookings or budget history and
  /// pauses affected active recurring rules.
  Future<void> archive({required String id, required DateTime archivedAt});

  /// Restores an archived category so it can be selected again. Recurring
  /// rules paused by the archive stay paused until resumed manually.
  Future<void> restore({required String id});
}
