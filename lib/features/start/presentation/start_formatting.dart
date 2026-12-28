import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../domain/start_calculations.dart';

/// Label for the equivalent previous-month period, e.g. `1.–12. November`.
String startPeriodLabel(StartMonthWindow window) {
  return AppFormats.dayRangeMonth(
    fromDay: window.previousFrom.day,
    toDay: window.previousTo.day,
    month: window.previousFrom,
  );
}

/// Relative change label for the start page. Missing previous values are `neu`,
/// two zeros `0 %`, and near-zero changes `0 %`.
String startComparisonText({
  required int currentCents,
  required int previousCents,
  required AppLocalizations l10n,
}) {
  final double? percent = startComparisonPercent(
    currentCents: currentCents,
    previousCents: previousCents,
  );
  if (percent == null) {
    return currentCents == 0
        ? l10n.startComparisonZero
        : l10n.startComparisonNew;
  }
  if (percent.abs() < 0.05) {
    return l10n.startComparisonZero;
  }
  return AppFormats.signedPercent(percent);
}

/// Savings-rate value without its label, e.g. `7,3 %` or `—`.
String startSavingsRateValue({
  required int cashflowCents,
  required int incomeCents,
  required AppLocalizations l10n,
}) {
  final double? percent = startSavingsRatePercent(
    cashflowCents: cashflowCents,
    incomeCents: incomeCents,
  );
  if (percent == null) {
    return l10n.startSavingsRateUnavailable;
  }
  return '${AppFormats.decimalOne(percent)} %';
}

/// Signed currency text used by the start hero and wealth delta.
String startSignedCurrencyText(int cents) {
  if (cents > 0) {
    return '+${AppFormats.currencyCents(cents)}';
  }
  return AppFormats.currencyCents(cents);
}
