import 'budget.dart';

abstract interface class BudgetRepository {
  /// Latest active version with `effective_month <= month`.
  Future<Budget?> effectiveForMonth({
    required String categoryId,
    required String month,
  });

  Future<List<Budget>> activeVersionsForCategory(String categoryId);

  Future<void> insert(Budget budget);

  /// Soft-deletes all active versions of a category.
  Future<void> softDeleteVersions({
    required String categoryId,
    required DateTime deletedAt,
  });
}
