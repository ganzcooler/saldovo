import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/budgets/domain/budget_calculation.dart';
import 'package:saldovo/features/budgets/domain/budget_overview.dart';
import 'package:saldovo/features/budgets/domain/budget.dart';

void main() {
  group('budget calculations', () {
    test('remaining is budget minus consumption without clamping', () {
      expect(
        budgetRemainingCents(budgetCents: 50000, consumptionCents: 30000),
        20000,
      );
      expect(
        budgetRemainingCents(budgetCents: 50000, consumptionCents: 50000),
        0,
      );
      expect(
        budgetRemainingCents(budgetCents: 50000, consumptionCents: 65000),
        -15000,
      );
      expect(
        budgetRemainingCents(budgetCents: 50000, consumptionCents: -12000),
        62000,
      );
    });

    test('percent rounds half away from zero and may be negative', () {
      expect(budgetPercent(budgetCents: 10000, consumptionCents: 0), 0);
      expect(budgetPercent(budgetCents: 10000, consumptionCents: 3335), 33);
      expect(budgetPercent(budgetCents: 10000, consumptionCents: 3365), 34);
      expect(budgetPercent(budgetCents: 10000, consumptionCents: 5000), 50);
      expect(budgetPercent(budgetCents: 10000, consumptionCents: 10000), 100);
      expect(budgetPercent(budgetCents: 10000, consumptionCents: 15000), 150);
      expect(budgetPercent(budgetCents: 10000, consumptionCents: -10000), -100);
      // Exact halves round away from zero in both directions.
      expect(budgetPercent(budgetCents: 1000, consumptionCents: 5), 1);
      expect(budgetPercent(budgetCents: 1000, consumptionCents: -5), -1);
      expect(budgetPercent(budgetCents: 2000, consumptionCents: 1), 0);
      expect(budgetPercent(budgetCents: 3, consumptionCents: 1), 33);
      expect(budgetPercent(budgetCents: 3, consumptionCents: 2), 67);
      expect(budgetPercent(budgetCents: 3, consumptionCents: -1), -33);
      expect(budgetPercent(budgetCents: 3, consumptionCents: -2), -67);
    });

    test('percent rejects non-positive budget amounts', () {
      expect(
        () => budgetPercent(budgetCents: 0, consumptionCents: 100),
        throwsArgumentError,
      );
      expect(
        () => budgetPercent(budgetCents: -100, consumptionCents: 100),
        throwsArgumentError,
      );
    });

    test('over-budget is strict and bar fill is clamped between 0 and 1', () {
      expect(
        isBudgetOver(budgetCents: 10000, consumptionCents: 10000),
        isFalse,
      );
      expect(isBudgetOver(budgetCents: 10000, consumptionCents: 10001), isTrue);
      expect(budgetBarFraction(budgetCents: 10000, consumptionCents: -500), 0);
      expect(budgetBarFraction(budgetCents: 10000, consumptionCents: 0), 0);
      expect(
        budgetBarFraction(budgetCents: 10000, consumptionCents: 5000),
        0.5,
      );
      expect(budgetBarFraction(budgetCents: 10000, consumptionCents: 10000), 1);
      expect(budgetBarFraction(budgetCents: 10000, consumptionCents: 15000), 1);
    });

    test('overview exposes derived progress values', () {
      const Budget budget = Budget(
        id: 'b',
        categoryId: 'c',
        amountCents: 10000,
        effectiveMonth: '2026-12',
      );
      const BudgetOverview normal = BudgetOverview(
        budget: budget,
        categoryName: 'Lebensmittel',
        consumptionCents: 5000,
      );
      expect(normal.remainingCents, 5000);
      expect(normal.percent, 50);
      expect(normal.isOverBudget, isFalse);
      expect(normal.barFraction, 0.5);

      const BudgetOverview over = BudgetOverview(
        budget: budget,
        categoryName: 'Lebensmittel',
        consumptionCents: 12000,
      );
      expect(over.remainingCents, -2000);
      expect(over.percent, 120);
      expect(over.isOverBudget, isTrue);
      expect(over.barFraction, 1);
    });
  });
}
