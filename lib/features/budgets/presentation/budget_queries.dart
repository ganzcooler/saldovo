import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/domain/name_key.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_queries.dart';
import '../../transactions/presentation/transactions_revision.dart';
import '../data/budget_repository_provider.dart';
import '../domain/budget.dart';
import '../domain/budget_overview.dart';

part 'budget_queries.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

/// Combined budget management data for the running month.
class BudgetManagementData {
  const BudgetManagementData({
    required this.overviews,
    required this.activeCategories,
  });

  final List<BudgetOverview> overviews;
  final List<Category> activeCategories;

  /// Active categories that do not yet have an effective budget this month.
  List<Category> get availableCategories {
    final Set<String> budgeted = overviews
        .map((BudgetOverview overview) => overview.categoryId)
        .toSet();
    final List<Category> available = activeCategories
        .where((Category category) => !budgeted.contains(category.id))
        .toList();
    available.sort(
      (Category a, Category b) => compareGermanNames(a.name, b.name),
    );
    return available;
  }
}

@Riverpod(retry: _noRetry)
Future<BudgetManagementData> budgetManagementData(Ref ref, String month) async {
  ref.watch(transactionsRevisionProvider);
  final List<Category> categories = await ref.watch(
    allCategoriesProvider.future,
  );
  final List<Category> activeCategories = categories
      .where((Category category) => category.archivedAt == null)
      .toList(growable: false);
  final List<Budget> budgets = await ref
      .watch(budgetRepositoryProvider)
      .effectiveBudgetsForMonth(month);
  final Map<String, int> consumption = budgets.isEmpty
      ? const <String, int>{}
      : await ref
            .watch(budgetRepositoryProvider)
            .consumptionsForMonth(
              month: month,
              categoryIds: budgets.map((Budget budget) => budget.categoryId),
            );
  final Map<String, Category> categoriesById = <String, Category>{
    for (final Category category in categories) category.id: category,
  };
  final List<BudgetOverview> overviews = <BudgetOverview>[];
  for (final Budget budget in budgets) {
    final Category? category = categoriesById[budget.categoryId];
    if (category == null) {
      continue;
    }
    overviews.add(
      BudgetOverview(
        budget: budget,
        categoryName: category.name,
        categoryIcon: category.icon,
        categoryColor: category.color,
        categoryArchived: category.archivedAt != null,
        consumptionCents: consumption[budget.categoryId] ?? 0,
      ),
    );
  }
  overviews.sort(
    (BudgetOverview a, BudgetOverview b) =>
        compareGermanNames(a.categoryName, b.categoryName),
  );
  return BudgetManagementData(
    overviews: overviews,
    activeCategories: activeCategories,
  );
}
