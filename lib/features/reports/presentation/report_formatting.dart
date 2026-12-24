import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../domain/monthly_report.dart';
import '../domain/monthly_report_calculations.dart';

const List<String> _monthAbbreviations = <String>[
  'Jan',
  'Feb',
  'Mär',
  'Apr',
  'Mai',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Okt',
  'Nov',
  'Dez',
];

/// Full German month and year, e.g. `November 2026`.
String reportMonthTitle(String month) =>
    AppFormats.monthYear(parseReportMonth(month));

/// German month name only, e.g. `November`.
String reportMonthName(String month) =>
    AppFormats.monthName(parseReportMonth(month));

/// Short German month name with period, e.g. `Nov.`.
String reportMonthAbbreviation(String month) {
  final DateTime date = parseReportMonth(month);
  return '${_monthAbbreviations[date.month - 1]}.';
}

/// Short month label with two-digit year, e.g. `Nov 26`.
String reportMonthShort(String month) {
  final DateTime date = parseReportMonth(month);
  final String year = (date.year % 100).toString().padLeft(2, '0');
  return '${_monthAbbreviations[date.month - 1]} $year';
}

/// Signed Euro amount: positive values get a leading `+`, zero stays plain.
String reportSignedCurrency(int cents) {
  if (cents > 0) {
    return '+${AppFormats.currencyCents(cents)}';
  }
  return AppFormats.currencyCents(cents);
}

/// Negative expense display used in cashflow and top-expense rows.
String reportExpenseCurrency(int cents) {
  if (cents <= 0) {
    return AppFormats.currencyCents(0);
  }
  return AppFormats.currencyCents(-cents);
}

/// Spoken signed amount for semantics labels, e.g. `plus 12,50 Euro` or
/// `minus 12,50 Euro`.
String reportSemanticSignedCurrency(int cents) {
  if (cents > 0) {
    return 'plus ${AppFormats.semanticCurrencyCents(cents)}';
  }
  return AppFormats.semanticCurrencyCents(cents);
}

/// Signed one-decimal number without unit, e.g. `+2,3` or `−1,5`.
String reportSignedDecimalOne(double value) {
  final String magnitude = AppFormats.decimalOne(value.abs());
  if (magnitude == '0,0') {
    return magnitude;
  }
  if (value > 0) {
    return '+$magnitude';
  }
  if (value < 0) {
    return '\u2212$magnitude';
  }
  return magnitude;
}

/// Full-month comparison text for the report, e.g. `+12,5 %`, `neu`, `0 %`
/// or `—` for an empty month / missing previous month.
String _signedPercentText(double percent, AppLocalizations l10n) {
  if (percent.abs() < 0.05) {
    return l10n.reportComparisonZero;
  }
  return AppFormats.signedPercent(percent);
}

String reportComparisonText({
  required int currentCents,
  required int previousCents,
  required bool hasPreviousMonth,
  required bool currentMonthEmpty,
  required AppLocalizations l10n,
}) {
  if (!hasPreviousMonth || currentMonthEmpty) {
    return l10n.reportUnavailableValue;
  }
  if (previousCents == 0) {
    return currentCents == 0
        ? l10n.reportComparisonZero
        : l10n.reportComparisonNew;
  }
  return _signedPercentText(
    reportComparisonPercent(
      currentCents: currentCents,
      previousCents: previousCents,
    )!,
    l10n,
  );
}

String reportComparisonPercentText({
  required int currentCents,
  required int previousCents,
  required AppLocalizations l10n,
}) {
  final double? percent = reportComparisonPercent(
    currentCents: currentCents,
    previousCents: previousCents,
  );
  if (percent == null) {
    return l10n.reportComparisonNew;
  }
  return _signedPercentText(percent, l10n);
}

String reportSavingsRateText({
  required int cashflowCents,
  required int incomeCents,
  required AppLocalizations l10n,
}) {
  final double? rate = reportSavingsRatePercent(
    cashflowCents: cashflowCents,
    incomeCents: incomeCents,
  );
  if (rate == null) {
    return l10n.reportSavingsRateUnavailable;
  }
  return l10n.reportSavingsRateDefined('${AppFormats.decimalOne(rate)} %');
}

/// Percentage-point change of the savings rate when both months define one.
String? reportSavingsRateDeltaText({
  required int currentCashflowCents,
  required int currentIncomeCents,
  required int previousCashflowCents,
  required int previousIncomeCents,
  required bool hasPreviousMonth,
  required bool currentMonthEmpty,
  required AppLocalizations l10n,
}) {
  if (!hasPreviousMonth || currentMonthEmpty) {
    return null;
  }
  final double? current = reportSavingsRatePercent(
    cashflowCents: currentCashflowCents,
    incomeCents: currentIncomeCents,
  );
  final double? previous = reportSavingsRatePercent(
    cashflowCents: previousCashflowCents,
    incomeCents: previousIncomeCents,
  );
  if (current == null || previous == null) {
    return null;
  }
  return l10n.reportPercentagePoints(
    reportSignedDecimalOne(current - previous),
  );
}

String reportCategoryPreviousText({
  required ReportCategoryRow row,
  required MonthlyReport report,
  required AppLocalizations l10n,
}) {
  if (!report.hasPreviousMonth) {
    return l10n.reportUnavailableValue;
  }
  final String previousMonth = reportMonthAbbreviation(
    shiftReportMonth(report.month, -1),
  );
  if (!row.previousActive) {
    return l10n.reportCategoryPreviousMissing(previousMonth);
  }
  final String previous = l10n.reportCategoryPrevious(
    previousMonth,
    AppFormats.currencyCents(row.previousNetCents),
  );
  if (row.netExpenseCents > 0 && row.previousNetCents > 0) {
    final String change = reportComparisonPercentText(
      currentCents: row.netExpenseCents,
      previousCents: row.previousNetCents,
      l10n: l10n,
    );
    return l10n.reportCategoryPreviousWithChange(previous, change);
  }
  return previous;
}

String? reportCategorySplitText(ReportCategoryRow row, AppLocalizations l10n) {
  if (row.incomeCents <= 0) {
    return null;
  }
  if (row.expenseCents > 0) {
    return l10n.reportCategorySplit(
      AppFormats.currencyCents(row.expenseCents),
      AppFormats.currencyCents(row.incomeCents),
    );
  }
  return l10n.reportCategoryIncomeOnly(
    AppFormats.currencyCents(row.incomeCents),
  );
}

String reportCategoryPreviousSemanticText({
  required ReportCategoryRow row,
  required MonthlyReport report,
  required AppLocalizations l10n,
}) {
  if (!report.hasPreviousMonth) {
    return l10n.reportUnavailableValue;
  }
  final String previousMonth = reportMonthAbbreviation(
    shiftReportMonth(report.month, -1),
  );
  if (!row.previousActive) {
    return l10n.reportCategoryPreviousMissing(previousMonth);
  }
  final String previous = l10n.reportCategoryPrevious(
    previousMonth,
    AppFormats.semanticCurrencyCents(row.previousNetCents),
  );
  if (row.netExpenseCents > 0 && row.previousNetCents > 0) {
    final String change = reportComparisonPercentText(
      currentCents: row.netExpenseCents,
      previousCents: row.previousNetCents,
      l10n: l10n,
    );
    return l10n.reportCategoryPreviousWithChange(previous, change);
  }
  return previous;
}

String? reportCategorySplitSemanticText(
  ReportCategoryRow row,
  AppLocalizations l10n,
) {
  if (row.incomeCents <= 0) {
    return null;
  }
  if (row.expenseCents > 0) {
    return l10n.reportCategorySplit(
      AppFormats.semanticCurrencyCents(row.expenseCents),
      AppFormats.semanticCurrencyCents(row.incomeCents),
    );
  }
  return l10n.reportCategoryIncomeOnly(
    AppFormats.semanticCurrencyCents(row.incomeCents),
  );
}

String reportCategoryName(ReportCategoryRow row, AppLocalizations l10n) {
  return row.category?.name ?? l10n.captureWithoutCategory;
}

/// Short day.month label for top expense rows, e.g. `05.11.`.
String reportDayMonthShort(String occurredAt) {
  if (occurredAt.length < 10) {
    return occurredAt;
  }
  final String day = occurredAt.substring(8, 10);
  final String month = occurredAt.substring(5, 7);
  return '$day.$month.';
}
