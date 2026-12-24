import '../../../core/domain/name_key.dart';
import '../../budgets/domain/budget.dart';
import '../../categories/domain/category.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_statistics.dart';
import 'monthly_report.dart';

/// Formats a calendar month as `YYYY-MM`.
String formatReportMonth(DateTime value) {
  final DateTime local = value.isUtc ? value.toLocal() : value;
  final String year = local.year.toString().padLeft(4, '0');
  final String month = local.month.toString().padLeft(2, '0');
  return '$year-$month';
}

/// Parses a valid `YYYY-MM` month to the first day of that month.
DateTime parseReportMonth(String month) {
  if (month.length != 7 || month[4] != '-') {
    throw ArgumentError.value(month, 'month', 'must be YYYY-MM');
  }
  final int? year = int.tryParse(month.substring(0, 4));
  final int? monthNumber = int.tryParse(month.substring(5, 7));
  if (year == null ||
      monthNumber == null ||
      monthNumber < 1 ||
      monthNumber > 12) {
    throw ArgumentError.value(month, 'month', 'must be YYYY-MM');
  }
  return DateTime(year, monthNumber, 1);
}

/// Continuous month index (`year * 12 + month - 1`) for arithmetic.
int reportMonthIndex(String month) {
  final DateTime date = parseReportMonth(month);
  return date.year * 12 + (date.month - 1);
}

String reportMonthFromIndex(int index) {
  final int year = index ~/ 12;
  final int month = index % 12 + 1;
  return '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
}

/// Shifts a `YYYY-MM` month by [delta] calendar months.
String shiftReportMonth(String month, int delta) {
  return reportMonthFromIndex(reportMonthIndex(month) + delta);
}

/// The last completed calendar month before [now].
String lastCompletedReportMonth(DateTime now) {
  return shiftReportMonth(formatReportMonth(now), -1);
}

/// All months from [from] to [to] inclusive, in chronological order.
List<String> reportMonthsBetween(String from, String to) {
  final int start = reportMonthIndex(from);
  final int end = reportMonthIndex(to);
  if (end < start) {
    return const <String>[];
  }
  return <String>[
    for (int index = start; index <= end; index++) reportMonthFromIndex(index),
  ];
}

/// Whether a previous calendar month exists in the ledger history.
bool reportHasPreviousMonth({
  required String month,
  required String? firstLedgerMonth,
}) {
  return firstLedgerMonth != null &&
      reportMonthIndex(month) > reportMonthIndex(firstLedgerMonth);
}

/// Earliest month offered by the month picker and chevrons.
String reportEarliestSelectableMonth({
  required String? firstLedgerMonth,
  required String lastCompletedMonth,
}) {
  if (firstLedgerMonth == null) {
    return lastCompletedMonth;
  }
  return reportMonthIndex(firstLedgerMonth) <=
          reportMonthIndex(lastCompletedMonth)
      ? firstLedgerMonth
      : lastCompletedMonth;
}

/// Last up to [maxMonths] closed months up to and including [month], starting
/// at the first ledger month when history is shorter.
List<String> reportTrendMonths({
  required String month,
  required String? firstLedgerMonth,
  int maxMonths = 12,
}) {
  final int selected = reportMonthIndex(month);
  int start = selected - maxMonths + 1;
  if (firstLedgerMonth == null) {
    start = selected;
  } else {
    final int first = reportMonthIndex(firstLedgerMonth);
    if (first > selected) {
      start = selected;
    } else if (first > start) {
      start = first;
    }
  }
  return <String>[
    for (int index = start; index <= selected; index++)
      reportMonthFromIndex(index),
  ];
}

/// Up to [maxMonths] months used for the forecast median. Months before the
/// first ledger entry are excluded; months without bookings inside the range
/// remain and count as zero.
List<String> reportForecastMonths({
  required String month,
  required String? firstLedgerMonth,
  int maxMonths = 6,
}) {
  if (firstLedgerMonth == null) {
    return const <String>[];
  }
  final int selected = reportMonthIndex(month);
  final int first = reportMonthIndex(firstLedgerMonth);
  if (first > selected) {
    return const <String>[];
  }
  final int span = selected - first + 1;
  final int count = span < maxMonths ? span : maxMonths;
  final int start = selected - count + 1;
  return <String>[
    for (int index = start; index <= selected; index++)
      reportMonthFromIndex(index),
  ];
}

/// Relative change against the absolute previous value in percent.
double? reportComparisonPercent({
  required int currentCents,
  required int previousCents,
}) {
  if (previousCents == 0) {
    return null;
  }
  return (currentCents - previousCents) / previousCents.abs() * 100;
}

/// Savings rate (`cashflow / income * 100`), or `null` without income.
double? reportSavingsRatePercent({
  required int cashflowCents,
  required int incomeCents,
}) {
  if (incomeCents <= 0) {
    return null;
  }
  return cashflowCents / incomeCents * 100;
}

/// Median of [values] in cents. For an even count the arithmetic mean of the
/// two middle values is rounded half away from zero to whole cents.
int? medianRoundedCents(List<int> values) {
  if (values.isEmpty) {
    return null;
  }
  final List<int> sorted = List<int>.of(values)..sort();
  final int mid = sorted.length ~/ 2;
  if (sorted.length.isOdd) {
    return sorted[mid];
  }
  final int sum = sorted[mid - 1] + sorted[mid];
  final int magnitude = (sum.abs() + 1) ~/ 2;
  return sum.isNegative ? -magnitude : magnitude;
}

/// Builds the automatic forecast from the monthly cashflows of the history
/// window. Anchor is the selected month's end net worth.
MonthlyForecast buildMonthlyForecast({
  required String selectedMonth,
  required String? firstLedgerMonth,
  required int anchorCents,
  required Map<String, int> cashflowByMonth,
}) {
  final List<String> months = reportForecastMonths(
    month: selectedMonth,
    firstLedgerMonth: firstLedgerMonth,
  );
  final List<ForecastMonth> forecastMonths = <ForecastMonth>[
    for (final String month in months)
      ForecastMonth(month: month, cashflowCents: cashflowByMonth[month] ?? 0),
  ];
  if (forecastMonths.length < 3) {
    return MonthlyForecast(
      status: ForecastStatus.unavailable,
      anchorCents: anchorCents,
      months: forecastMonths,
    );
  }
  final int median = medianRoundedCents(<int>[
    for (final ForecastMonth month in forecastMonths) month.cashflowCents,
  ])!;
  final ForecastStatus status = forecastMonths.length < 6
      ? ForecastStatus.provisional
      : ForecastStatus.available;
  return MonthlyForecast(
    status: status,
    anchorCents: anchorCents,
    months: forecastMonths,
    medianCashflowCents: median,
    points: <ForecastPoint>[
      for (int n = 1; n <= 12; n++)
        ForecastPoint(
          n: n,
          month: shiftReportMonth(selectedMonth, n),
          valueCents: anchorCents + median * n,
        ),
    ],
  );
}

/// Pure aggregation of all data shown by the monthly report.
MonthlyReport buildMonthlyReport({
  required String month,
  required String today,
  required String? firstLedgerMonth,
  required TransactionPeriodTotals currentTotals,
  TransactionPeriodTotals previousTotals = const TransactionPeriodTotals(
    incomeCents: 0,
    expenseCents: 0,
    adjustmentCents: 0,
    count: 0,
  ),
  required Map<String?, CategoryMonthTotals> currentCategoryTotals,
  Map<String?, CategoryMonthTotals> previousCategoryTotals =
      const <String?, CategoryMonthTotals>{},
  required List<Category> categories,
  List<Budget> effectiveBudgets = const <Budget>[],
  required int netWorthStartCents,
  required Map<String, int> trendEndCents,
  required Map<String, int> cashflowByMonth,
  required List<Transaction> topExpenses,
  String uncategorizedName = 'Ohne Kategorie',
}) {
  final String currentMonth = formatReportMonth(DateTime.parse(today));
  final String lastCompletedMonth = lastCompletedReportMonth(
    DateTime.parse(today),
  );
  final bool hasPreviousMonth = reportHasPreviousMonth(
    month: month,
    firstLedgerMonth: firstLedgerMonth,
  );
  final Map<String, Category> categoriesById = <String, Category>{
    for (final Category category in categories) category.id: category,
  };

  final List<ReportCategoryRow> categoryRows = <ReportCategoryRow>[];
  for (final MapEntry<String?, CategoryMonthTotals> entry
      in currentCategoryTotals.entries) {
    final CategoryMonthTotals totals = entry.value;
    if (!totals.hasActivity) {
      continue;
    }
    final String? categoryId = entry.key;
    final Category? category = categoryId == null
        ? null
        : categoriesById[categoryId];
    if (categoryId != null && category == null) {
      continue;
    }
    final CategoryMonthTotals? previous = hasPreviousMonth
        ? previousCategoryTotals[categoryId]
        : null;
    categoryRows.add(
      ReportCategoryRow(
        category: category,
        expenseCents: totals.expenseCents,
        incomeCents: totals.incomeCents,
        previousActive: previous?.hasActivity ?? false,
        previousNetCents: previous?.netExpenseCents ?? 0,
      ),
    );
  }
  categoryRows.sort((ReportCategoryRow a, ReportCategoryRow b) {
    final int byNet = b.netExpenseCents.compareTo(a.netExpenseCents);
    if (byNet != 0) {
      return byNet;
    }
    return compareGermanNames(
      a.category?.name ?? uncategorizedName,
      b.category?.name ?? uncategorizedName,
    );
  });
  int maxPositiveNet = 0;
  for (final ReportCategoryRow row in categoryRows) {
    if (row.netExpenseCents > maxPositiveNet) {
      maxPositiveNet = row.netExpenseCents;
    }
  }

  final List<ReportBudgetRow> budgetRows = <ReportBudgetRow>[];
  for (final Budget budget in effectiveBudgets) {
    final Category? category = categoriesById[budget.categoryId];
    if (category == null) {
      continue;
    }
    final int actual =
        currentCategoryTotals[budget.categoryId]?.netExpenseCents ?? 0;
    final int? previousActual = hasPreviousMonth
        ? previousCategoryTotals[budget.categoryId]?.netExpenseCents ?? 0
        : null;
    budgetRows.add(
      ReportBudgetRow(
        budget: budget,
        category: category,
        actualCents: actual,
        previousActualCents: previousActual,
        isNewInMonth: budget.effectiveMonth == month,
      ),
    );
  }
  budgetRows.sort((ReportBudgetRow a, ReportBudgetRow b) {
    final int byActual = b.actualCents.compareTo(a.actualCents);
    if (byActual != 0) {
      return byActual;
    }
    return compareGermanNames(a.category.name, b.category.name);
  });

  final int netWorthEndCents =
      trendEndCents[month] ??
      trendEndCents[shiftReportMonth(month, 1)] ??
      netWorthStartCents;
  final List<String> trendMonths = reportTrendMonths(
    month: month,
    firstLedgerMonth: firstLedgerMonth,
  );
  final List<WealthPoint> trend = <WealthPoint>[
    for (final String trendMonth
        in trendMonths.isEmpty ? <String>[month] : trendMonths)
      WealthPoint(
        month: trendMonth,
        endCents: trendEndCents[trendMonth] ?? netWorthStartCents,
      ),
  ];

  final MonthlyForecast forecast = buildMonthlyForecast(
    selectedMonth: month,
    firstLedgerMonth: firstLedgerMonth,
    anchorCents: netWorthEndCents,
    cashflowByMonth: cashflowByMonth,
  );

  final List<LargestExpense> largestExpenses = <LargestExpense>[
    for (final Transaction transaction in topExpenses.take(5))
      LargestExpense(
        transaction: transaction,
        category: transaction.categoryId == null
            ? null
            : categoriesById[transaction.categoryId],
      ),
  ];

  return MonthlyReport(
    month: month,
    currentMonth: currentMonth,
    lastCompletedMonth: lastCompletedMonth,
    firstLedgerMonth: firstLedgerMonth,
    hasPreviousMonth: hasPreviousMonth,
    currentMonthEmpty: currentTotals.count == 0,
    incomeCents: currentTotals.incomeCents,
    expenseCents: currentTotals.expenseCents,
    adjustmentCents: currentTotals.adjustmentCents,
    previousIncomeCents: hasPreviousMonth ? previousTotals.incomeCents : 0,
    previousExpenseCents: hasPreviousMonth ? previousTotals.expenseCents : 0,
    categoryRows: categoryRows,
    categoryMaxPositiveNetCents: maxPositiveNet,
    budgetRows: budgetRows,
    netWorthStartCents: netWorthStartCents,
    netWorthEndCents: netWorthEndCents,
    trend: trend,
    forecast: forecast,
    largestExpenses: largestExpenses,
  );
}
