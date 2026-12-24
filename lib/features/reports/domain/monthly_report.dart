import 'package:freezed_annotation/freezed_annotation.dart';

import '../../budgets/domain/budget.dart';
import '../../budgets/domain/budget_calculation.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction.dart';

part 'monthly_report.freezed.dart';

/// Availability of the automatic net-worth forecast.
enum ForecastStatus { available, provisional, unavailable }

/// One category line of the monthly report (current month activity plus
/// previous-month comparison data).
@freezed
abstract class ReportCategoryRow with _$ReportCategoryRow {
  const factory ReportCategoryRow({
    Category? category,
    required int expenseCents,
    required int incomeCents,
    @Default(false) bool previousActive,
    @Default(0) int previousNetCents,
  }) = _ReportCategoryRow;

  const ReportCategoryRow._();

  String? get categoryId => category?.id;

  int get netExpenseCents => expenseCents - incomeCents;

  bool get isIncome => netExpenseCents < 0;

  bool get hasMixedActivity => expenseCents > 0 && incomeCents > 0;

  /// Relative bar against the largest positive net category of the month.
  double barFraction(int maxPositiveNetCents) {
    if (netExpenseCents <= 0 || maxPositiveNetCents <= 0) {
      return 0;
    }
    final double fraction = netExpenseCents / maxPositiveNetCents;
    return fraction > 1 ? 1 : fraction;
  }
}

/// One effective budget line for the selected month.
@freezed
abstract class ReportBudgetRow with _$ReportBudgetRow {
  const factory ReportBudgetRow({
    required Budget budget,
    required Category category,
    required int actualCents,
    int? previousActualCents,
    @Default(false) bool isNewInMonth,
  }) = _ReportBudgetRow;

  const ReportBudgetRow._();

  String get categoryId => category.id;

  int get budgetCents => budget.amountCents;

  bool get archived => category.archivedAt != null;

  int get remainingCents => budgetRemainingCents(
    budgetCents: budgetCents,
    consumptionCents: actualCents,
  );

  int get percent =>
      budgetPercent(budgetCents: budgetCents, consumptionCents: actualCents);

  bool get isOverBudget =>
      isBudgetOver(budgetCents: budgetCents, consumptionCents: actualCents);

  double get barFraction => budgetBarFraction(
    budgetCents: budgetCents,
    consumptionCents: actualCents,
  );
}

/// One historical month used by the forecast median.
@freezed
abstract class ForecastMonth with _$ForecastMonth {
  const factory ForecastMonth({
    required String month,
    required int cashflowCents,
  }) = _ForecastMonth;
}

/// One projected month after the selected month.
@freezed
abstract class ForecastPoint with _$ForecastPoint {
  const factory ForecastPoint({
    required int n,
    required String month,
    required int valueCents,
  }) = _ForecastPoint;
}

/// Median-based net-worth forecast anchored at the selected month's end.
@freezed
abstract class MonthlyForecast with _$MonthlyForecast {
  const factory MonthlyForecast({
    required ForecastStatus status,
    required int anchorCents,
    @Default(<ForecastMonth>[]) List<ForecastMonth> months,
    int? medianCashflowCents,
    @Default(<ForecastPoint>[]) List<ForecastPoint> points,
  }) = _MonthlyForecast;

  const MonthlyForecast._();

  bool get isAvailable => status != ForecastStatus.unavailable;

  bool get isProvisional => status == ForecastStatus.provisional;

  ForecastPoint? get endPoint => points.isEmpty ? null : points.last;

  int get usedMonthCount => months.length;
}

/// Net worth at the end of one calendar month.
@freezed
abstract class WealthPoint with _$WealthPoint {
  const factory WealthPoint({required String month, required int endCents}) =
      _WealthPoint;
}

/// One of the five largest expense bookings of the month.
@freezed
abstract class LargestExpense with _$LargestExpense {
  const factory LargestExpense({
    required Transaction transaction,
    Category? category,
  }) = _LargestExpense;

  const LargestExpense._();

  String? get categoryId => category?.id;
}

/// Complete monthly report data for one completed calendar month.
@freezed
abstract class MonthlyReport with _$MonthlyReport {
  const factory MonthlyReport({
    required String month,
    required String currentMonth,
    required String lastCompletedMonth,
    String? firstLedgerMonth,
    @Default(false) bool hasPreviousMonth,
    @Default(false) bool currentMonthEmpty,
    @Default(0) int incomeCents,
    @Default(0) int expenseCents,
    @Default(0) int adjustmentCents,
    @Default(0) int previousIncomeCents,
    @Default(0) int previousExpenseCents,
    @Default(<ReportCategoryRow>[]) List<ReportCategoryRow> categoryRows,
    @Default(0) int categoryMaxPositiveNetCents,
    @Default(<ReportBudgetRow>[]) List<ReportBudgetRow> budgetRows,
    @Default(0) int netWorthStartCents,
    @Default(0) int netWorthEndCents,
    @Default(<WealthPoint>[]) List<WealthPoint> trend,
    @Default(
      MonthlyForecast(status: ForecastStatus.unavailable, anchorCents: 0),
    )
    MonthlyForecast forecast,
    @Default(<LargestExpense>[]) List<LargestExpense> largestExpenses,
  }) = _MonthlyReport;

  const MonthlyReport._();

  int get cashflowCents => incomeCents - expenseCents;

  int get previousCashflowCents => previousIncomeCents - previousExpenseCents;

  int get wealthDeltaCents => netWorthEndCents - netWorthStartCents;

  bool get hasAdjustments => adjustmentCents != 0;

  /// Categories with net >= 0, including zero-net mixed categories.
  List<ReportCategoryRow> get expenseCategoryRows => <ReportCategoryRow>[
    for (final ReportCategoryRow row in categoryRows)
      if (!row.isIncome) row,
  ];

  /// Categories with net < 0 in their own income block.
  List<ReportCategoryRow> get incomeCategoryRows => <ReportCategoryRow>[
    for (final ReportCategoryRow row in categoryRows)
      if (row.isIncome) row,
  ];
}
