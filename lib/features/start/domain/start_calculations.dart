import '../../../core/domain/name_key.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/time/wall_clock.dart';
import '../../budgets/domain/budget_calculation.dart' as calc;
import '../../categories/domain/category.dart';

/// Inclusive local date windows for the running month and the equivalent
/// previous-month period (day 1 to today, capped at the previous month's end).
final class StartMonthWindow {
  const StartMonthWindow({
    required this.today,
    required this.currentFrom,
    required this.currentTo,
    required this.previousFrom,
    required this.previousTo,
  });

  final DateTime today;
  final DateTime currentFrom;
  final DateTime currentTo;
  final DateTime previousFrom;
  final DateTime previousTo;

  String get currentFromDate => WallClock.formatDate(currentFrom);
  String get currentToDate => WallClock.formatDate(currentTo);
  String get previousFromDate => WallClock.formatDate(previousFrom);
  String get previousToDate => WallClock.formatDate(previousTo);

  String get previousPeriodLabel {
    final String month = AppFormats.monthName(previousFrom);
    if (previousFrom.day == previousTo.day) {
      return '${previousFrom.day}. $month';
    }
    return '${previousFrom.day}.\u2013${previousTo.day}. $month';
  }
}

/// Resolves the running-month and same-period previous-month boundaries.
StartMonthWindow startMonthWindow(DateTime now) {
  final DateTime today = WallClock.dateOnly(now);
  final DateTime currentFrom = DateTime(today.year, today.month, 1);
  final DateTime previousFrom = DateTime(today.year, today.month - 1, 1);
  final int previousLastDay = DateTime(today.year, today.month, 0).day;
  final int previousToDay = today.day < previousLastDay
      ? today.day
      : previousLastDay;
  return StartMonthWindow(
    today: today,
    currentFrom: currentFrom,
    currentTo: today,
    previousFrom: previousFrom,
    previousTo: DateTime(previousFrom.year, previousFrom.month, previousToDay),
  );
}

/// Relative change between two cent values as a signed one-decimal German
/// percentage. Missing previous values are `neu`, two zeros are `0 %`.
String compareCents(int currentCents, int previousCents) {
  if (previousCents == 0) {
    return currentCents == 0 ? '0 %' : 'neu';
  }
  final double percent = (currentCents - previousCents) / previousCents * 100;
  if (percent.abs() < 0.05) {
    return '0 %';
  }
  final String magnitude = percent
      .abs()
      .toStringAsFixed(1)
      .replaceAll('.', ',');
  final String sign = percent > 0 ? '+' : '\u2212';
  return '$sign$magnitude %';
}

/// Savings-rate value without label: `7,3 %`, negative values with a minus,
/// or an em dash when income is 0.
String savingsRateValue({
  required int cashflowCents,
  required int incomeCents,
}) {
  if (incomeCents <= 0) {
    return '\u2014';
  }
  final double percent = cashflowCents / incomeCents * 100;
  final String magnitude = percent
      .abs()
      .toStringAsFixed(1)
      .replaceAll('.', ',');
  final String sign = percent < 0 && magnitude != '0,0' ? '\u2212' : '';
  return '$sign$magnitude %';
}

/// Signed currency text used by the start hero and wealth delta.
String signedCurrencyText(int cents) {
  if (cents > 0) {
    return '+${AppFormats.currencyCents(cents)}';
  }
  return AppFormats.currencyCents(cents);
}

/// One category line on the start page: current and previous net expenses plus
/// an optional effective budget amount.
final class StartCategoryRow {
  const StartCategoryRow({
    required this.category,
    required this.actualCents,
    required this.previousCents,
    this.budgetCents,
  });

  final Category category;
  final int actualCents;
  final int previousCents;
  final int? budgetCents;

  bool get hasBudget => budgetCents != null;

  int get remainingCents => budgetCents == null
      ? 0
      : calc.budgetRemainingCents(
          budgetCents: budgetCents!,
          consumptionCents: actualCents,
        );

  int get percent => budgetCents == null
      ? 0
      : calc.budgetPercent(
          budgetCents: budgetCents!,
          consumptionCents: actualCents,
        );

  bool get isOverBudget =>
      budgetCents != null &&
      calc.isBudgetOver(
        budgetCents: budgetCents!,
        consumptionCents: actualCents,
      );

  double get budgetBarFraction => budgetCents == null
      ? 0
      : calc.budgetBarFraction(
          budgetCents: budgetCents!,
          consumptionCents: actualCents,
        );

  double relativeBarFraction(int maxActualCents) {
    if (actualCents <= 0 || maxActualCents <= 0) {
      return 0;
    }
    final double fraction = actualCents / maxActualCents;
    return fraction > 1 ? 1 : fraction;
  }
}

/// Selected category lines plus the maximum current actual among all candidate
/// categories (used for relative bars of unbudgeted rows).
final class StartCategorySelection {
  const StartCategorySelection({
    required this.rows,
    required this.maxActualCents,
  });

  final List<StartCategoryRow> rows;
  final int maxActualCents;
}

/// Top 6 current categories plus every budgeted category outside the top 6,
/// deduplicated, sorted by actual descending (German name tie-break), capped at
/// 10 rows. Budgeted archived categories are included with 0 actual.
StartCategorySelection selectStartCategoryRows({
  required List<Category> categories,
  required Map<String, int> currentActuals,
  required Map<String, int> previousActuals,
  required Map<String, int> budgetAmounts,
  int topCount = 6,
  int maxRows = 10,
}) {
  final Map<String, Category> categoriesById = <String, Category>{
    for (final Category category in categories) category.id: category,
  };
  final Set<String> candidateIds = <String>{
    ...currentActuals.keys,
    ...budgetAmounts.keys,
  };
  final List<StartCategoryRow> candidates = <StartCategoryRow>[];
  for (final String id in candidateIds) {
    final Category? category = categoriesById[id];
    if (category == null) {
      continue;
    }
    final int? budget = budgetAmounts[id];
    candidates.add(
      StartCategoryRow(
        category: category,
        actualCents: currentActuals[id] ?? 0,
        previousCents: previousActuals[id] ?? 0,
        budgetCents: budget != null && budget > 0 ? budget : null,
      ),
    );
  }
  candidates.sort((StartCategoryRow a, StartCategoryRow b) {
    final int byActual = b.actualCents.compareTo(a.actualCents);
    if (byActual != 0) {
      return byActual;
    }
    return compareGermanNames(a.category.name, b.category.name);
  });

  int maxActualCents = 0;
  for (final StartCategoryRow row in candidates) {
    if (row.actualCents > maxActualCents) {
      maxActualCents = row.actualCents;
    }
  }

  final List<StartCategoryRow> selected = <StartCategoryRow>[];
  final List<StartCategoryRow> top = candidates.take(topCount).toList();
  selected.addAll(top);
  final Set<String> selectedIds = top
      .map((StartCategoryRow row) => row.category.id)
      .toSet();
  for (final StartCategoryRow row in candidates.skip(topCount)) {
    if (selected.length >= maxRows) {
      break;
    }
    if (row.hasBudget && !selectedIds.contains(row.category.id)) {
      selected.add(row);
    }
  }
  final List<StartCategoryRow> limited = selected.length > maxRows
      ? selected.sublist(0, maxRows)
      : selected;
  return StartCategorySelection(
    rows: List<StartCategoryRow>.unmodifiable(limited),
    maxActualCents: maxActualCents,
  );
}
