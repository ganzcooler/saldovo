import 'budget.dart';

abstract interface class BudgetRepository {
  /// Latest active version with `effective_month <= month`.
  Future<Budget?> effectiveForMonth({
    required String categoryId,
    required String month,
  });

  /// Latest active version per category with `effective_month <= month`.
  Future<List<Budget>> effectiveBudgetsForMonth(String month);

  Future<List<Budget>> activeVersionsForCategory(String categoryId);

  /// Net consumption (expenses minus income) of a category in a month.
  Future<int> consumptionForMonth({
    required String categoryId,
    required String month,
  });

  /// Net consumption per requested category for a month; absent keys are 0.
  Future<Map<String, int>> consumptionsForMonth({
    required String month,
    required Iterable<String> categoryIds,
  });

  Future<void> insert(Budget budget);

  /// Creates or updates the budget version of the month containing [now].
  ///
  /// An existing active version for that month is updated in place; otherwise
  /// a new version with `effective_month` of [now] is inserted. Past months
  /// keep their versions.
  Future<Budget> setCurrentAmount({
    required String categoryId,
    required int amountCents,
    required DateTime now,
  });

  /// Soft-deletes all active versions of a category.
  Future<void> softDeleteVersions({
    required String categoryId,
    required DateTime deletedAt,
  });
}
