import 'package:freezed_annotation/freezed_annotation.dart';

import 'budget.dart';
import 'budget_calculation.dart';

part 'budget_overview.freezed.dart';

/// One budget line for a month: the effective version, category snapshot and
/// net consumption.
@freezed
abstract class BudgetOverview with _$BudgetOverview {
  const factory BudgetOverview({
    required Budget budget,
    required String categoryName,
    String? categoryIcon,
    String? categoryColor,
    @Default(false) bool categoryArchived,
    @Default(0) int consumptionCents,
  }) = _BudgetOverview;

  const BudgetOverview._();

  String get categoryId => budget.categoryId;

  int get budgetCents => budget.amountCents;

  int get remainingCents => budgetRemainingCents(
    budgetCents: budgetCents,
    consumptionCents: consumptionCents,
  );

  int get percent => budgetPercent(
    budgetCents: budgetCents,
    consumptionCents: consumptionCents,
  );

  bool get isOverBudget => isBudgetOver(
    budgetCents: budgetCents,
    consumptionCents: consumptionCents,
  );

  double get barFraction => budgetBarFraction(
    budgetCents: budgetCents,
    consumptionCents: consumptionCents,
  );
}
