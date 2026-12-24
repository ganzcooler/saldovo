import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_tappable.dart';
import '../domain/monthly_report.dart';
import '../domain/monthly_report_calculations.dart';
import 'report_formatting.dart';

/// Opens the month grid sheet for closed calendar months.
Future<String?> showReportMonthPickerSheet({
  required BuildContext context,
  required MonthlyReport report,
  required String selectedMonth,
  FocusNode? returnFocusTo,
}) {
  final AppLocalizations l10n = context.l10n;
  final String earliest = reportEarliestSelectableMonth(
    firstLedgerMonth: report.firstLedgerMonth,
    lastCompletedMonth: report.lastCompletedMonth,
  );
  final List<String> months = report.firstLedgerMonth == null
      ? <String>[report.lastCompletedMonth]
      : reportMonthsBetween(earliest, report.lastCompletedMonth);
  return showAppSheet<String>(
    context: context,
    title: l10n.reportPickMonth,
    returnFocusTo: returnFocusTo,
    child: _MonthPickerBody(
      months: months,
      selectedMonth: selectedMonth,
      currentMonth: report.currentMonth,
      showRunningMonth: report.firstLedgerMonth != null,
    ),
  );
}

class _MonthPickerBody extends StatelessWidget {
  const _MonthPickerBody({
    required this.months,
    required this.selectedMonth,
    required this.currentMonth,
    required this.showRunningMonth,
  });

  final List<String> months;
  final String selectedMonth;
  final String currentMonth;
  final bool showRunningMonth;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l10n.reportPickMonthIntro,
          style: SaldovoTypography.body.copyWith(color: colors.muted),
        ),
        const SizedBox(height: SaldovoSpacing.md),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            const double gap = SaldovoSpacing.xs;
            final double cellWidth = (constraints.maxWidth - gap * 2) / 3;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: <Widget>[
                for (final String month in months)
                  SizedBox(
                    width: cellWidth,
                    child: _MonthCell(
                      month: month,
                      selected: month == selectedMonth,
                      onTap: () => Navigator.of(context).pop(month),
                    ),
                  ),
                if (showRunningMonth)
                  SizedBox(
                    width: cellWidth,
                    child: _RunningMonthCell(month: currentMonth),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.month,
    required this.selected,
    required this.onTap,
  });

  final String month;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final DateTime date = parseReportMonth(month);
    final String label = AppFormats.monthYear(date);
    return AppTappable(
      key: ValueKey<String>('report-month-cell-$month'),
      semanticsLabel: label,
      selected: selected,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.field),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.xs,
          vertical: SaldovoSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.primarySoft : colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
          border: Border.all(color: selected ? colors.primary : colors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              AppFormats.monthName(date),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SaldovoTypography.rowTitle.copyWith(
                color: selected ? colors.primary : colors.ink,
              ),
            ),
            Text(
              date.year.toString(),
              style: SaldovoTypography.rowDetail.copyWith(
                color: selected ? colors.primary : colors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RunningMonthCell extends StatelessWidget {
  const _RunningMonthCell({required this.month});

  final String month;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final DateTime date = parseReportMonth(month);
    final String label = AppFormats.monthYear(date);
    return Semantics(
      key: const ValueKey<String>('report-month-cell-running'),
      button: true,
      enabled: false,
      label: l10n.reportMonthRunning(label),
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.xs,
          vertical: SaldovoSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surface2,
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
          border: Border.all(color: colors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              AppFormats.monthName(date),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SaldovoTypography.rowTitle.copyWith(color: colors.muted),
            ),
            Text(
              l10n.reportMonthRunning(date.year.toString()),
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the forecast method sheet describing median, anchor, used months,
/// exclusions and status.
Future<void> showReportForecastMethodSheet({
  required BuildContext context,
  required MonthlyReport report,
  FocusNode? returnFocusTo,
}) {
  final AppLocalizations l10n = context.l10n;
  return showAppSheet<void>(
    context: context,
    title: l10n.reportForecastSheetTitle,
    returnFocusTo: returnFocusTo,
    child: _ForecastMethodBody(report: report),
  );
}

class _ForecastMethodBody extends StatelessWidget {
  const _ForecastMethodBody({required this.report});

  final MonthlyReport report;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final MonthlyForecast forecast = report.forecast;
    final ForecastPoint? endPoint = forecast.endPoint;
    final String statusText;
    final Color statusBg;
    final Color statusFg;
    switch (forecast.status) {
      case ForecastStatus.available:
        statusText = l10n.reportForecastStatusAvailable(
          forecast.usedMonthCount,
        );
        statusBg = colors.primarySoft;
        statusFg = colors.primary;
      case ForecastStatus.provisional:
        statusText = l10n.reportForecastStatusProvisional(
          forecast.usedMonthCount,
        );
        statusBg = colors.accentSoft;
        statusFg = colors.accentText;
      case ForecastStatus.unavailable:
        statusText = l10n.reportForecastStatusUnavailable(
          forecast.usedMonthCount,
        );
        statusBg = colors.surface2;
        statusFg = colors.muted;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            key: const ValueKey<String>('report-forecast-status'),
            padding: const EdgeInsets.symmetric(
              horizontal: SaldovoSpacing.xs,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(SaldovoRadii.pill),
            ),
            child: Text(
              statusText,
              style: SaldovoTypography.label.copyWith(color: statusFg),
            ),
          ),
        ),
        const SizedBox(height: SaldovoSpacing.sm),
        Text(
          l10n.reportForecastSheetIntro(reportMonthTitle(report.month)),
          style: SaldovoTypography.body.copyWith(color: colors.muted),
        ),
        const SizedBox(height: SaldovoSpacing.md),
        Text(
          l10n.reportForecastUsedMonths.toUpperCase(),
          style: SaldovoTypography.section.copyWith(color: colors.muted),
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        if (forecast.months.isEmpty)
          Text(
            l10n.reportForecastNoMonths,
            style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
          )
        else ...<Widget>[
          for (
            int index = 0;
            index < forecast.months.length;
            index++
          ) ...<Widget>[
            _ForecastMonthRow(month: forecast.months[index]),
            if (index < forecast.months.length - 1)
              Divider(height: 1, color: colors.line),
          ],
        ],
        const SizedBox(height: SaldovoSpacing.sm),
        Container(
          padding: const EdgeInsets.all(SaldovoSpacing.sm),
          decoration: BoxDecoration(
            color: colors.surface2,
            borderRadius: BorderRadius.circular(SaldovoRadii.field),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (forecast.isAvailable &&
                  forecast.medianCashflowCents != null &&
                  endPoint != null) ...<Widget>[
                Text(
                  l10n.reportForecastMedian(
                    reportSignedCurrency(forecast.medianCashflowCents!),
                  ),
                  style: SaldovoTypography.body.copyWith(color: colors.ink),
                ),
                const SizedBox(height: SaldovoSpacing.xxs),
                Text(
                  l10n.reportForecastAnchor(
                    AppFormats.currencyCents(forecast.anchorCents),
                    reportMonthShort(endPoint.month),
                    AppFormats.currencyCents(endPoint.valueCents),
                  ),
                  style: SaldovoTypography.body.copyWith(color: colors.muted),
                ),
              ] else ...<Widget>[
                Text(
                  l10n.reportForecastNoForecastTitle,
                  style: SaldovoTypography.body.copyWith(color: colors.ink),
                ),
                const SizedBox(height: SaldovoSpacing.xxs),
                Text(
                  l10n.reportForecastNoForecastDescription(
                    forecast.usedMonthCount,
                  ),
                  style: SaldovoTypography.body.copyWith(color: colors.muted),
                ),
                const SizedBox(height: SaldovoSpacing.xxs),
                Text(
                  l10n.reportForecastAnchorOnly(
                    AppFormats.currencyCents(forecast.anchorCents),
                  ),
                  style: SaldovoTypography.body.copyWith(color: colors.muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: SaldovoSpacing.md),
        Text(
          l10n.reportForecastExcludedTitle.toUpperCase(),
          style: SaldovoTypography.section.copyWith(color: colors.muted),
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        Text(
          l10n.reportForecastExcludedText,
          style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
        ),
        const SizedBox(height: SaldovoSpacing.lg),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const ValueKey<String>('report-forecast-close'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.actionClose),
          ),
        ),
      ],
    );
  }
}

class _ForecastMonthRow extends StatelessWidget {
  const _ForecastMonthRow({required this.month});

  final ForecastMonth month;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final Color valueColor = month.cashflowCents > 0
        ? colors.positive
        : month.cashflowCents < 0
        ? colors.negative
        : colors.muted;
    return Padding(
      key: ValueKey<String>('report-forecast-month-${month.month}'),
      padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.xs),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              reportMonthTitle(month.month),
              style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
            ),
          ),
          const SizedBox(width: SaldovoSpacing.xs),
          Text(
            reportSignedCurrency(month.cashflowCents),
            style: SaldovoTypography.amountSmall.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}
