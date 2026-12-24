import 'category.dart';

abstract interface class CategoryRepository {
  Future<List<Category>> getAll();

  Future<Category?> getById(String id);

  Future<void> insert(Category category);

  Future<void> update(Category category);
}
