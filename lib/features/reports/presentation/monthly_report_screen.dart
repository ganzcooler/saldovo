import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_icon_action.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../categories/presentation/category_presentation.dart';
import '../../categories/presentation/category_queries.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/presentation/transaction_actions.dart';
import '../domain/monthly_report.dart';
import '../domain/monthly_report_calculations.dart';
import 'monthly_report_chart.dart';
import 'monthly_report_provider.dart';
import 'monthly_report_sheets.dart';
import 'report_formatting.dart';

DateTime _systemNow() => DateTime.now();

/// Local clock for the monthly report; overridable in tests/E2E journeys.
final Provider<DateTime Function()> monthlyReportClockProvider =
    Provider<DateTime Function()>((Ref ref) => _systemNow);

/// Monthly report for a completed calendar month: cashflow, categories,
/// budgets, wealth with 12-month trend/forecast and largest expenses.
class MonthlyReportScreen extends ConsumerStatefulWidget {
  const MonthlyReportScreen({super.key, this.clock});

  /// Optional clock override; defaults to [monthlyReportClockProvider].
  final DateTime Function()? clock;

  @override
  ConsumerState<MonthlyReportScreen> createState() =>
      _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends ConsumerState<MonthlyReportScreen> {
  late final DateTime Function() _clock;
  late DateTime _today;
  late String _month;
  MonthlyReport? _lastReport;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _titleFocusNode = FocusNode(debugLabel: 'report-title');
  final FocusNode _monthPickerFocusNode = FocusNode(
    debugLabel: 'report-month-picker',
  );
  final FocusNode _forecastInfoFocusNode = FocusNode(
    debugLabel: 'report-forecast-info',
  );

  @override
  void initState() {
    super.initState();
    _clock = widget.clock ?? ref.read(monthlyReportClockProvider);
    _today = WallClock.dateOnly(_clock());
    _month = lastCompletedReportMonth(_today);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _titleFocusNode.dispose();
    _monthPickerFocusNode.dispose();
    _forecastInfoFocusNode.dispose();
    super.dispose();
  }

  void _selectMonth(String month) {
    if (month == _month) {
      return;
    }
    setState(() => _month = month);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _openMonthPicker(
    MonthlyReport report, {
    FocusNode? returnFocusTo,
  }) async {
    final String? picked = await showReportMonthPickerSheet(
      context: context,
      report: report,
      selectedMonth: report.month,
      returnFocusTo: returnFocusTo,
    );
    if (!mounted || picked == null) {
      return;
    }
    _selectMonth(picked);
  }

  Future<void> _openForecastMethod(MonthlyReport report) async {
    await showReportForecastMethodSheet(
      context: context,
      report: report,
      returnFocusTo: _forecastInfoFocusNode,
    );
  }

  Future<void> _openTransaction(String transactionId) async {
    await openTransactionDetailById(
      context: context,
      ref: ref,
      transactionId: transactionId,
      clock: _clock,
    );
  }

  void _openCategory(MonthlyReport report, String? categoryId) {
    final DateTime month = parseReportMonth(report.month);
    if (categoryId == null) {
      TransactionsRoute.uncategorizedMonth(month: month).go(context);
    } else {
      TransactionsRoute.categoryMonth(
        categoryId: categoryId,
        month: month,
      ).go(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String todayKey = WallClock.formatDate(_today);
    final MonthlyReportQuery query = (
      month: _month,
      today: todayKey,
      uncategorizedName: l10n.captureWithoutCategory,
    );
    final AsyncValue<MonthlyReport> reportAsync = ref.watch(
      monthlyReportProvider(query),
    );
    final MonthlyReport? freshReport = reportAsync.value;
    if (freshReport != null) {
      _lastReport = freshReport;
    }
    final MonthlyReport? displayedReport = freshReport ?? _lastReport;
    final String displayedMonth = displayedReport?.month ?? _month;
    final String title = reportMonthTitle(displayedMonth);

    Widget buildContent(MonthlyReport report) {
      return _MonthlyReportContent(
        report: report,
        scrollController: _scrollController,
        monthPickerFocusNode: _monthPickerFocusNode,
        forecastInfoFocusNode: _forecastInfoFocusNode,
        onSelectMonth: _selectMonth,
        onOpenPicker: () => unawaited(
          _openMonthPicker(report, returnFocusTo: _monthPickerFocusNode),
        ),
        onOpenCategory: (String? categoryId) =>
            _openCategory(report, categoryId),
        onOpenBudget: (String categoryId) => _openCategory(report, categoryId),
        onOpenForecast: () => unawaited(_openForecastMethod(report)),
        onOpenExpense: (String transactionId) =>
            unawaited(_openTransaction(transactionId)),
      );
    }

    return AppScreenScaffold(
      title: title,
      titleKey: const ValueKey<String>('report-month-title'),
      titleFocusNode: _titleFocusNode,
      titleSemanticsLabel: '$title, ${l10n.reportPickMonth}',
      onTitleTap: displayedReport == null
          ? null
          : () => unawaited(
              _openMonthPicker(displayedReport, returnFocusTo: _titleFocusNode),
            ),
      showBackButton: true,
      child: reportAsync.when(
        loading: () => displayedReport == null
            ? const DelayedSkeleton(child: _MonthlyReportSkeleton())
            : buildContent(displayedReport),
        error: (Object error, StackTrace stackTrace) => ScreenErrorState(
          title: l10n.reportLoadError,
          description: l10n.errorUnexpected,
          onRetry: () {
            ref.invalidate(monthlyReportProvider(query));
            ref.invalidate(allCategoriesProvider);
          },
        ),
        data: buildContent,
      ),
    );
  }
}

class _MonthlyReportContent extends StatelessWidget {
  const _MonthlyReportContent({
    required this.report,
    required this.scrollController,
    required this.monthPickerFocusNode,
    required this.forecastInfoFocusNode,
    required this.onSelectMonth,
    required this.onOpenPicker,
    required this.onOpenCategory,
    required this.onOpenBudget,
    required this.onOpenForecast,
    required this.onOpenExpense,
  });

  final MonthlyReport report;
  final ScrollController scrollController;
  final FocusNode monthPickerFocusNode;
  final FocusNode forecastInfoFocusNode;
  final ValueChanged<String> onSelectMonth;
  final VoidCallback onOpenPicker;
  final ValueChanged<String?> onOpenCategory;
  final ValueChanged<String> onOpenBudget;
  final VoidCallback onOpenForecast;
  final ValueChanged<String> onOpenExpense;

  @override
  Widget build(BuildContext context) {
    final String earliest = reportEarliestSelectableMonth(
      firstLedgerMonth: report.firstLedgerMonth,
      lastCompletedMonth: report.lastCompletedMonth,
    );
    final bool canPrevious =
        reportMonthIndex(report.month) > reportMonthIndex(earliest);
    final bool canNext =
        reportMonthIndex(report.month) <
        reportMonthIndex(report.lastCompletedMonth);
    return SingleChildScrollView(
      key: const ValueKey<String>('report-scroll'),
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.xs,
        SaldovoSpacing.md,
        SaldovoSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _MonthHeader(
            report: report,
            canPrevious: canPrevious,
            canNext: canNext,
            onPrevious: () => onSelectMonth(shiftReportMonth(report.month, -1)),
            onNext: () => onSelectMonth(shiftReportMonth(report.month, 1)),
            onOpenPicker: onOpenPicker,
            pickerFocusNode: monthPickerFocusNode,
          ),
          const SizedBox(height: SaldovoSpacing.md),
          _CashflowHero(report: report),
          const SizedBox(height: SaldovoSpacing.lg),
          _CategoriesSection(report: report, onTap: onOpenCategory),
          const SizedBox(height: SaldovoSpacing.lg),
          if (report.budgetRows.isNotEmpty) ...<Widget>[
            _BudgetsSection(report: report, onTap: onOpenBudget),
            const SizedBox(height: SaldovoSpacing.lg),
          ],
          _WealthSection(
            report: report,
            forecastInfoFocusNode: forecastInfoFocusNode,
            onOpenForecast: onOpenForecast,
          ),
          const SizedBox(height: SaldovoSpacing.lg),
          _LargestExpensesSection(report: report, onTap: onOpenExpense),
        ],
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.report,
    required this.canPrevious,
    required this.canNext,
    required this.onPrevious,
    required this.onNext,
    required this.onOpenPicker,
    required this.pickerFocusNode,
  });

  final MonthlyReport report;
  final bool canPrevious;
  final bool canNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onOpenPicker;
  final FocusNode pickerFocusNode;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String monthTitle = reportMonthTitle(report.month);
    return Row(
      key: const ValueKey<String>('report-header'),
      children: <Widget>[
        AppIconAction(
          key: const ValueKey<String>('report-month-prev'),
          icon: Icons.chevron_left,
          label: l10n.reportPreviousMonth,
          onPressed: canPrevious ? onPrevious : null,
        ),
        Expanded(
          child: AppTappable(
            key: const ValueKey<String>('report-header-picker'),
            focusNode: pickerFocusNode,
            semanticsLabel:
                '${l10n.reportHeaderEyebrow}, $monthTitle, '
                '${l10n.reportPickMonth}',
            excludeSemantics: true,
            borderRadius: BorderRadius.circular(SaldovoRadii.field),
            onTap: onOpenPicker,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SaldovoSpacing.xs,
                vertical: 4,
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: SaldovoSpacing.xs,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    l10n.reportHeaderEyebrow,
                    key: const ValueKey<String>('report-header-eyebrow'),
                    style: SaldovoTypography.label.copyWith(
                      color: colors.muted,
                    ),
                  ),
                  Container(
                    key: const ValueKey<String>('report-local-badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: SaldovoSpacing.xs,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(SaldovoRadii.pill),
                      border: Border.all(color: colors.line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.reportLocalBadge,
                          style: SaldovoTypography.label.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AppIconAction(
          key: const ValueKey<String>('report-month-next'),
          icon: Icons.chevron_right,
          label: l10n.reportNextMonth,
          onPressed: canNext ? onNext : null,
        ),
      ],
    );
  }
}

class _CashflowHero extends StatelessWidget {
  const _CashflowHero({required this.report});

  final MonthlyReport report;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final int cashflow = report.cashflowCents;
    final String amountText = report.currentMonthEmpty
        ? AppFormats.currencyCents(0)
        : reportSignedCurrency(cashflow);
    final Color amountColor = report.currentMonthEmpty || cashflow == 0
        ? colors.muted
        : cashflow > 0
        ? colors.primary
        : colors.negative;
    final String savingsText = reportSavingsRateText(
      cashflowCents: cashflow,
      incomeCents: report.incomeCents,
      l10n: l10n,
    );
    final String? savingsDelta = reportSavingsRateDeltaText(
      currentCashflowCents: cashflow,
      currentIncomeCents: report.incomeCents,
      previousCashflowCents: report.previousCashflowCents,
      previousIncomeCents: report.previousIncomeCents,
      hasPreviousMonth: report.hasPreviousMonth,
      currentMonthEmpty: report.currentMonthEmpty,
      l10n: l10n,
    );
    final String savingsPill = savingsDelta == null
        ? savingsText
        : '$savingsText · $savingsDelta';
    final String comparison;
    if (report.currentMonthEmpty) {
      comparison = l10n.reportHeroNoBookings;
    } else if (report.hasPreviousMonth) {
      final String previousName = reportMonthName(
        shiftReportMonth(report.month, -1),
      );
      comparison = l10n.reportHeroCompare(
        reportComparisonText(
          currentCents: cashflow,
          previousCents: report.previousCashflowCents,
          hasPreviousMonth: report.hasPreviousMonth,
          currentMonthEmpty: report.currentMonthEmpty,
          l10n: l10n,
        ),
        previousName,
      );
    } else {
      comparison = l10n.reportNoPreviousMonth;
    }
    final String incomeComparison = reportComparisonText(
      currentCents: report.incomeCents,
      previousCents: report.previousIncomeCents,
      hasPreviousMonth: report.hasPreviousMonth,
      currentMonthEmpty: report.currentMonthEmpty,
      l10n: l10n,
    );
    final String expenseComparison = reportComparisonText(
      currentCents: report.expenseCents,
      previousCents: report.previousExpenseCents,
      hasPreviousMonth: report.hasPreviousMonth,
      currentMonthEmpty: report.currentMonthEmpty,
      l10n: l10n,
    );
    final String cashflowComparison = reportComparisonText(
      currentCents: cashflow,
      previousCents: report.previousCashflowCents,
      hasPreviousMonth: report.hasPreviousMonth,
      currentMonthEmpty: report.currentMonthEmpty,
      l10n: l10n,
    );
    final Color incomeColor = report.incomeCents > 0
        ? colors.positive
        : report.incomeCents < 0
        ? colors.negative
        : colors.muted;
    final Color expenseColor = report.expenseCents > 0
        ? colors.negative
        : report.expenseCents < 0
        ? colors.positive
        : colors.muted;
    final Color rowCashflowColor = cashflow > 0
        ? colors.primary
        : cashflow < 0
        ? colors.negative
        : colors.muted;
    return Container(
      key: const ValueKey<String>('report-cashflow-hero'),
      padding: const EdgeInsets.all(SaldovoSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.reportCashflowLabel(reportMonthTitle(report.month)),
            style: SaldovoTypography.label.copyWith(color: colors.muted),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amountText,
              key: const ValueKey<String>('report-cashflow-amount'),
              style: SaldovoTypography.hero.copyWith(
                fontSize: 38,
                color: amountColor,
              ),
            ),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          Wrap(
            spacing: SaldovoSpacing.xs,
            runSpacing: SaldovoSpacing.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: SaldovoSpacing.xs,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.primarySoft,
                  borderRadius: BorderRadius.circular(SaldovoRadii.pill),
                ),
                child: Text(
                  savingsPill,
                  key: const ValueKey<String>('report-savings-rate'),
                  style: SaldovoTypography.label.copyWith(
                    color: colors.primary,
                    fontFeatures: SaldovoTypography.tabularFigures,
                  ),
                ),
              ),
              Text(
                comparison,
                key: const ValueKey<String>('report-hero-comparison'),
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                  fontFeatures: SaldovoTypography.tabularFigures,
                ),
              ),
            ],
          ),
          const SizedBox(height: SaldovoSpacing.sm),
          Divider(height: 1, color: colors.line),
          const SizedBox(height: SaldovoSpacing.sm),
          _FlowRow(
            label: l10n.reportIncome,
            valueKey: const ValueKey<String>('report-flow-income'),
            compareKey: const ValueKey<String>('report-flow-income-compare'),
            value: reportSignedCurrency(report.incomeCents),
            comparison: incomeComparison,
            valueColor: incomeColor,
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          _FlowRow(
            label: l10n.reportExpenses,
            valueKey: const ValueKey<String>('report-flow-expenses'),
            compareKey: const ValueKey<String>('report-flow-expenses-compare'),
            value: reportExpenseCurrency(report.expenseCents),
            comparison: expenseComparison,
            valueColor: expenseColor,
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          _FlowRow(
            label: l10n.reportCashflow,
            valueKey: const ValueKey<String>('report-flow-cashflow'),
            compareKey: const ValueKey<String>('report-flow-cashflow-compare'),
            value: reportSignedCurrency(cashflow),
            comparison: cashflowComparison,
            valueColor: rowCashflowColor,
          ),
        ],
      ),
    );
  }
}

class _FlowRow extends StatelessWidget {
  const _FlowRow({
    required this.label,
    required this.value,
    required this.comparison,
    required this.valueColor,
    required this.valueKey,
    required this.compareKey,
  });

  final String label;
  final String value;
  final String comparison;
  final Color valueColor;
  final Key valueKey;
  final Key compareKey;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              label,
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
          ),
        ),
        const SizedBox(width: SaldovoSpacing.xs),
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  key: valueKey,
                  style: SaldovoTypography.amount.copyWith(color: valueColor),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                comparison,
                key: compareKey,
                textAlign: TextAlign.end,
                style: SaldovoTypography.rowDetail.copyWith(
                  fontSize: 11,
                  color: colors.muted,
                  fontFeatures: SaldovoTypography.tabularFigures,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: SaldovoTypography.title.copyWith(color: colors.ink),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
        if (trailing case final Widget trailing) ...<Widget>[
          const SizedBox(width: SaldovoSpacing.xs),
          trailing,
        ],
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _CategoriesSection extends StatelessWidget {
  const _CategoriesSection({required this.report, required this.onTap});

  final MonthlyReport report;
  final ValueChanged<String?> onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String subtitle = report.hasPreviousMonth
        ? l10n.reportCategorySectionSubtitle(
            reportMonthTitle(shiftReportMonth(report.month, -1)),
          )
        : l10n.reportCategorySectionSubtitleNoPrevious;
    final List<ReportCategoryRow> expenseRows = report.expenseCategoryRows;
    final List<ReportCategoryRow> incomeRows = report.incomeCategoryRows;
    final List<Widget> children = <Widget>[];
    if (report.categoryRows.isEmpty) {
      children.add(
        Padding(
          key: const ValueKey<String>('report-categories-empty'),
          padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.xs),
          child: EmptyState.hint(
            icon: Icons.donut_large_outlined,
            title: l10n.reportCategoriesEmptyTitle,
            description: l10n.reportCategoriesEmptyDescription,
          ),
        ),
      );
    } else {
      for (int index = 0; index < expenseRows.length; index++) {
        children.add(
          _CategoryRowItem(
            row: expenseRows[index],
            report: report,
            showDivider:
                index < expenseRows.length - 1 || incomeRows.isNotEmpty,
            onTap: () => onTap(expenseRows[index].categoryId),
          ),
        );
      }
      if (incomeRows.isNotEmpty) {
        children.add(
          Padding(
            key: const ValueKey<String>('report-categories-income-divider'),
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.sm,
              SaldovoSpacing.xs,
              SaldovoSpacing.sm,
              2,
            ),
            child: Row(
              children: <Widget>[
                Text(
                  l10n.reportIncomeBlock.toUpperCase(),
                  style: SaldovoTypography.label.copyWith(color: colors.muted),
                ),
                const SizedBox(width: SaldovoSpacing.xs),
                Expanded(child: Divider(height: 1, color: colors.line)),
              ],
            ),
          ),
        );
      }
      for (int index = 0; index < incomeRows.length; index++) {
        children.add(
          _CategoryRowItem(
            row: incomeRows[index],
            report: report,
            showDivider: index < incomeRows.length - 1,
            onTap: () => onTap(incomeRows[index].categoryId),
          ),
        );
      }
    }
    return Column(
      key: const ValueKey<String>('report-categories-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionHeader(title: l10n.categoriesTitle, subtitle: subtitle),
        const SizedBox(height: SaldovoSpacing.xs),
        _ReportCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    );
  }
}

class _CategoryRowItem extends StatelessWidget {
  const _CategoryRowItem({
    required this.row,
    required this.report,
    required this.showDivider,
    required this.onTap,
  });

  final ReportCategoryRow row;
  final MonthlyReport report;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String id = row.categoryId ?? 'none';
    final String name = reportCategoryName(row, l10n);
    final String previousText = reportCategoryPreviousText(
      row: row,
      report: report,
      l10n: l10n,
    );
    final String? splitText = reportCategorySplitText(row, l10n);
    final Color categoryColor = row.category == null
        ? colors.muted
        : categoryColorValue(row.category!.color);
    final Color amountColor = row.netExpenseCents < 0
        ? colors.positive
        : row.netExpenseCents > 0
        ? colors.ink
        : colors.muted;
    final String amountText = AppFormats.currencyCents(row.netExpenseCents);
    final double barFraction = row.barFraction(
      report.categoryMaxPositiveNetCents,
    );
    final String progressValueText = AppFormats.percent(
      barFraction,
      fractionDigits: 0,
    );
    final String semanticsLabel = <String>[
      name,
      AppFormats.semanticCurrencyCents(row.netExpenseCents),
      reportCategoryPreviousSemanticText(row: row, report: report, l10n: l10n),
      ?reportCategorySplitSemanticText(row, l10n),
    ].join(', ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppTappable(
          key: ValueKey<String>('report-category-$id'),
          semanticsLabel: semanticsLabel,
          borderRadius: BorderRadius.zero,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SaldovoSpacing.sm,
              vertical: SaldovoSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ExcludeSemantics(
                  child: Container(
                    width: SaldovoSizes.settingsIconContainer,
                    height: SaldovoSizes.settingsIconContainer,
                    decoration: BoxDecoration(
                      color: row.category == null
                          ? colors.surface2
                          : categoryColor.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: AppIcon(
                      row.category == null
                          ? Icons.sell_outlined
                          : categoryIconData(row.category!.icon),
                      size: SaldovoSizes.iconSmall,
                      color: categoryColor,
                    ),
                  ),
                ),
                const SizedBox(width: SaldovoSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ExcludeSemantics(
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.start,
                          spacing: SaldovoSpacing.xs,
                          runSpacing: 2,
                          children: <Widget>[
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SaldovoTypography.rowTitle.copyWith(
                                color: colors.ink,
                              ),
                            ),
                            Text(
                              amountText,
                              key: ValueKey<String>('report-category-net-$id'),
                              style: SaldovoTypography.amountSmall.copyWith(
                                color: amountColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: SaldovoSpacing.xs),
                      Semantics(
                        key: ValueKey<String>('report-category-progress-$id'),
                        container: true,
                        role: SemanticsRole.progressBar,
                        label: name,
                        value: progressValueText,
                        minValue: '0',
                        maxValue: '100',
                        child: ExcludeSemantics(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              SaldovoSizes.progressRadius,
                            ),
                            child: LinearProgressIndicator(
                              key: ValueKey<String>('report-category-bar-$id'),
                              value: barFraction,
                              minHeight: SaldovoSizes.progressHeight,
                              backgroundColor: colors.surface2,
                              color: categoryColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: SaldovoSpacing.xs),
                      ExcludeSemantics(
                        child: Wrap(
                          spacing: SaldovoSpacing.xs,
                          runSpacing: 2,
                          children: <Widget>[
                            Text(
                              previousText,
                              key: ValueKey<String>(
                                'report-category-previous-$id',
                              ),
                              style: SaldovoTypography.rowDetail.copyWith(
                                fontSize: 11,
                                color: colors.muted,
                                fontFeatures: SaldovoTypography.tabularFigures,
                              ),
                            ),
                            if (splitText != null)
                              Text(
                                splitText,
                                key: ValueKey<String>(
                                  'report-category-split-$id',
                                ),
                                style: SaldovoTypography.rowDetail.copyWith(
                                  fontSize: 11,
                                  color: colors.muted,
                                  fontFeatures:
                                      SaldovoTypography.tabularFigures,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.sm),
            child: Divider(height: 1, color: colors.line),
          ),
      ],
    );
  }
}

class _BudgetsSection extends StatelessWidget {
  const _BudgetsSection({required this.report, required this.onTap});

  final MonthlyReport report;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Column(
      key: const ValueKey<String>('report-budgets-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionHeader(
          title: l10n.budgetsTitle,
          subtitle: l10n.reportBudgetsSubtitle(reportMonthTitle(report.month)),
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        _ReportCard(
          child: Column(
            children: <Widget>[
              for (int index = 0; index < report.budgetRows.length; index++)
                _BudgetRowItem(
                  row: report.budgetRows[index],
                  showDivider: index < report.budgetRows.length - 1,
                  onTap: () => onTap(report.budgetRows[index].categoryId),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BudgetRowItem extends StatelessWidget {
  const _BudgetRowItem({
    required this.row,
    required this.showDivider,
    required this.onTap,
  });

  final ReportBudgetRow row;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String id = row.categoryId;
    final bool over = row.isOverBudget;
    final Color budgetColor = over ? colors.accentText : colors.primary;
    final Color barColor = over ? colors.accent : colors.primary;
    final String percentText = AppFormats.percentInt(row.percent);
    final String remainingText = over
        ? l10n.reportBudgetOver(
            AppFormats.currencyCents(row.remainingCents.abs()),
          )
        : l10n.reportBudgetRemaining(
            AppFormats.currencyCents(row.remainingCents),
          );
    final String previousText = row.previousActualCents == null
        ? l10n.reportUnavailableValue
        : AppFormats.currencyCents(row.previousActualCents!);
    final String previousSemantic = row.previousActualCents == null
        ? l10n.reportUnavailableValue
        : AppFormats.semanticCurrencyCents(row.previousActualCents!);
    final String remainingSemantic = over
        ? l10n.reportBudgetOver(
            AppFormats.semanticCurrencyCents(row.remainingCents.abs()),
          )
        : l10n.reportBudgetRemaining(
            AppFormats.semanticCurrencyCents(row.remainingCents),
          );
    final String progressValueText = AppFormats.percentInt(
      (row.barFraction * 100).round(),
    );
    final String semanticsLabel = <String>[
      row.category.name,
      if (row.archived) l10n.categoriesArchivedBadge,
      if (row.isNewInMonth) l10n.reportBudgetNewBadge,
      '${l10n.budgetsActualLabel} '
          '${AppFormats.semanticCurrencyCents(row.actualCents)}',
      '${l10n.budgetsBudgetLabel} '
          '${AppFormats.semanticCurrencyCents(row.budgetCents)}',
      percentText.replaceAll('\u00A0', ' '),
      remainingSemantic,
      '${l10n.reportBudgetPreviousLabel} $previousSemantic',
    ].join(', ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppTappable(
          key: ValueKey<String>('report-budget-$id'),
          semanticsLabel: semanticsLabel,
          borderRadius: BorderRadius.zero,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SaldovoSpacing.sm,
              vertical: SaldovoSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Wrap(
                              spacing: SaldovoSpacing.xs,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  row.category.name,
                                  style: SaldovoTypography.rowTitle.copyWith(
                                    color: colors.ink,
                                  ),
                                ),
                                if (row.archived) const CategoryArchivedBadge(),
                                if (row.isNewInMonth)
                                  Container(
                                    key: ValueKey<String>(
                                      'report-budget-new-$id',
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: SaldovoSpacing.xs,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.primarySoft,
                                      borderRadius: BorderRadius.circular(
                                        SaldovoRadii.pill,
                                      ),
                                    ),
                                    child: Text(
                                      l10n.reportBudgetNewBadge,
                                      style: SaldovoTypography.label.copyWith(
                                        color: colors.primary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: SaldovoSpacing.xs),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                l10n.budgetsActualLabel,
                                style: SaldovoTypography.label.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                              Text(
                                AppFormats.currencyCents(row.actualCents),
                                key: ValueKey<String>(
                                  'report-budget-actual-$id',
                                ),
                                style: SaldovoTypography.amountSmall.copyWith(
                                  color: over ? colors.accentText : colors.ink,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: SaldovoSpacing.xs),
                      Wrap(
                        spacing: SaldovoSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            l10n.budgetsBudgetLabel,
                            style: SaldovoTypography.rowDetail.copyWith(
                              color: colors.muted,
                            ),
                          ),
                          Text(
                            AppFormats.currencyCents(row.budgetCents),
                            key: ValueKey<String>('report-budget-amount-$id'),
                            style: SaldovoTypography.rowDetail.copyWith(
                              color: colors.ink,
                              fontFeatures: SaldovoTypography.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Semantics(
                  key: ValueKey<String>('report-budget-progress-$id'),
                  container: true,
                  role: SemanticsRole.progressBar,
                  label: l10n.budgetsProgressLabel,
                  value: progressValueText,
                  minValue: '0',
                  maxValue: '100',
                  child: ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        SaldovoSizes.progressRadius,
                      ),
                      child: LinearProgressIndicator(
                        key: ValueKey<String>('report-budget-bar-$id'),
                        value: row.barFraction,
                        minHeight: SaldovoSizes.progressHeight,
                        backgroundColor: colors.surface2,
                        color: barColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: SaldovoSpacing.xs),
                ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            percentText,
                            key: ValueKey<String>('report-budget-percent-$id'),
                            style: SaldovoTypography.amountSmall.copyWith(
                              color: budgetColor,
                            ),
                          ),
                          const SizedBox(width: SaldovoSpacing.xs),
                          Expanded(
                            child: Text(
                              remainingText,
                              key: ValueKey<String>(
                                'report-budget-remaining-$id',
                              ),
                              textAlign: TextAlign.end,
                              overflow: TextOverflow.ellipsis,
                              style: SaldovoTypography.rowDetail.copyWith(
                                color: budgetColor,
                                fontFeatures: SaldovoTypography.tabularFigures,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: SaldovoSpacing.xs,
                        children: <Widget>[
                          Text(
                            l10n.reportBudgetPreviousLabel,
                            style: SaldovoTypography.rowDetail.copyWith(
                              fontSize: 11,
                              color: colors.muted,
                            ),
                          ),
                          Text(
                            previousText,
                            key: ValueKey<String>('report-budget-previous-$id'),
                            style: SaldovoTypography.rowDetail.copyWith(
                              fontSize: 11,
                              color: colors.muted,
                              fontFeatures: SaldovoTypography.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.sm),
            child: Divider(height: 1, color: colors.line),
          ),
      ],
    );
  }
}

class _WealthSection extends StatelessWidget {
  const _WealthSection({
    required this.report,
    required this.forecastInfoFocusNode,
    required this.onOpenForecast,
  });

  final MonthlyReport report;
  final FocusNode forecastInfoFocusNode;
  final VoidCallback onOpenForecast;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final MonthlyForecast forecast = report.forecast;
    final ForecastPoint? endPoint = forecast.endPoint;
    final Color deltaColor = report.wealthDeltaCents > 0
        ? colors.positive
        : report.wealthDeltaCents < 0
        ? colors.negative
        : colors.muted;
    final String endText = AppFormats.currencyCents(report.netWorthEndCents);
    final String startText = AppFormats.currencyCents(
      report.netWorthStartCents,
    );
    final String deltaText = reportSignedCurrency(report.wealthDeltaCents);
    final String forecastEndText = forecast.isAvailable && endPoint != null
        ? l10n.reportChartForecastEnd(
            reportMonthShort(endPoint.month),
            AppFormats.currencyCents(endPoint.valueCents),
          )
        : l10n.reportUnavailableValue;
    final String forecastNote;
    switch (forecast.status) {
      case ForecastStatus.available:
        forecastNote = l10n.reportForecastNoteAvailable(
          forecast.usedMonthCount,
          reportSignedCurrency(forecast.medianCashflowCents ?? 0),
        );
      case ForecastStatus.provisional:
        forecastNote = l10n.reportForecastNoteProvisional(
          forecast.usedMonthCount,
          reportSignedCurrency(forecast.medianCashflowCents ?? 0),
        );
      case ForecastStatus.unavailable:
        forecastNote = l10n.reportForecastNoteUnavailable(
          forecast.usedMonthCount,
        );
    }
    return Column(
      key: const ValueKey<String>('report-wealth-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _ReportCard(
          child: Padding(
            padding: const EdgeInsets.all(SaldovoSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _SectionHeader(
                  title: l10n.reportWealthTitle,
                  subtitle: l10n.reportWealthSubtitle(
                    reportMonthTitle(report.month),
                  ),
                  trailing: AppIconAction(
                    key: const ValueKey<String>('report-forecast-info'),
                    icon: Icons.info_outline,
                    label: l10n.reportForecastMethodLabel,
                    focusNode: forecastInfoFocusNode,
                    onPressed: onOpenForecast,
                  ),
                ),
                const SizedBox(height: SaldovoSpacing.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    endText,
                    key: const ValueKey<String>('report-net-worth-end'),
                    style: SaldovoTypography.screenTitle.copyWith(
                      color: colors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.reportWealthDeltaInMonth(deltaText),
                  key: const ValueKey<String>('report-wealth-delta'),
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: deltaColor,
                    fontFeatures: SaldovoTypography.tabularFigures,
                  ),
                ),
                const SizedBox(height: SaldovoSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(SaldovoSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.surface2,
                    borderRadius: BorderRadius.circular(SaldovoRadii.field),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.reportWealthStart,
                              style: SaldovoTypography.label.copyWith(
                                color: colors.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                startText,
                                key: const ValueKey<String>(
                                  'report-wealth-start',
                                ),
                                style: SaldovoTypography.amountLarge.copyWith(
                                  color: colors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SaldovoSpacing.xs,
                        ),
                        child: AppIcon(
                          Icons.arrow_forward,
                          size: SaldovoSizes.iconSmall,
                          color: colors.faint,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Text(
                              l10n.reportWealthEnd,
                              style: SaldovoTypography.label.copyWith(
                                color: colors.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                endText,
                                key: const ValueKey<String>(
                                  'report-wealth-end',
                                ),
                                style: SaldovoTypography.amountLarge.copyWith(
                                  color: colors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (report.hasAdjustments) ...<Widget>[
                  const SizedBox(height: SaldovoSpacing.sm),
                  Semantics(
                    key: const ValueKey<String>('report-wealth-corrections'),
                    container: true,
                    label: l10n.reportWealthEquationSemantics(
                      reportSemanticSignedCurrency(report.cashflowCents),
                      reportSemanticSignedCurrency(report.adjustmentCents),
                      reportSemanticSignedCurrency(report.wealthDeltaCents),
                    ),
                    excludeSemantics: true,
                    child: Wrap(
                      spacing: SaldovoSpacing.xs,
                      runSpacing: 4,
                      children: <Widget>[
                        Text(
                          '${l10n.reportWealthCashflowLabel} '
                          '${reportSignedCurrency(report.cashflowCents)}',
                          style: SaldovoTypography.rowDetail.copyWith(
                            color: colors.muted,
                            fontFeatures: SaldovoTypography.tabularFigures,
                          ),
                        ),
                        Text(
                          '${l10n.reportWealthAdjustmentsLabel} '
                          '${reportSignedCurrency(report.adjustmentCents)}',
                          style: SaldovoTypography.rowDetail.copyWith(
                            color: colors.muted,
                            fontFeatures: SaldovoTypography.tabularFigures,
                          ),
                        ),
                        Text(
                          '= ${l10n.reportWealthDeltaLabel} '
                          '${reportSignedCurrency(report.wealthDeltaCents)}',
                          style: SaldovoTypography.amountSmall.copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: SaldovoSpacing.sm),
                MonthlyWealthChart(report: report),
                const SizedBox(height: SaldovoSpacing.xs),
                Wrap(
                  spacing: SaldovoSpacing.sm,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(width: 14, height: 2, color: colors.primary),
                        const SizedBox(width: 4),
                        Text(
                          l10n.reportChartHistoryLegend,
                          key: const ValueKey<String>('report-legend-history'),
                          style: SaldovoTypography.label.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ),
                    if (forecast.isAvailable)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const _DashedLegendSample(),
                          const SizedBox(width: 4),
                          Text(
                            l10n.reportChartForecastLegend,
                            key: const ValueKey<String>(
                              'report-legend-forecast',
                            ),
                            style: SaldovoTypography.label.copyWith(
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                    Text(
                      forecastEndText,
                      key: const ValueKey<String>('report-forecast-end'),
                      style: SaldovoTypography.label.copyWith(
                        color: colors.muted,
                        fontFeatures: SaldovoTypography.tabularFigures,
                      ),
                    ),
                  ],
                ),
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
                      Wrap(
                        spacing: SaldovoSpacing.xs,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            l10n.reportForecastTitle,
                            key: const ValueKey<String>(
                              'report-forecast-title',
                            ),
                            style: SaldovoTypography.rowTitle.copyWith(
                              color: colors.ink,
                            ),
                          ),
                          if (forecast.isProvisional)
                            Container(
                              key: const ValueKey<String>(
                                'report-forecast-provisional',
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: SaldovoSpacing.xs,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.accentSoft,
                                borderRadius: BorderRadius.circular(
                                  SaldovoRadii.pill,
                                ),
                              ),
                              child: Text(
                                l10n.reportForecastProvisional,
                                style: SaldovoTypography.label.copyWith(
                                  color: colors.accentText,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        forecastNote,
                        key: const ValueKey<String>('report-forecast-note'),
                        style: SaldovoTypography.rowDetail.copyWith(
                          color: colors.muted,
                          fontFeatures: SaldovoTypography.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedLegendSample extends StatelessWidget {
  const _DashedLegendSample();

  @override
  Widget build(BuildContext context) {
    final Color accent = context.saldovoColors.accent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < 3; i++) ...<Widget>[
          Container(width: 3, height: 2, color: accent),
          if (i < 2) const SizedBox(width: 2),
        ],
      ],
    );
  }
}

class _LargestExpensesSection extends StatelessWidget {
  const _LargestExpensesSection({required this.report, required this.onTap});

  final MonthlyReport report;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final List<LargestExpense> expenses = report.largestExpenses;
    return Column(
      key: const ValueKey<String>('report-largest-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionHeader(
          title: l10n.reportLargestTitle,
          subtitle: l10n.reportLargestSubtitle(reportMonthTitle(report.month)),
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        _ReportCard(
          child: expenses.isEmpty
              ? Padding(
                  key: const ValueKey<String>('report-largest-empty'),
                  padding: const EdgeInsets.symmetric(
                    vertical: SaldovoSpacing.xs,
                  ),
                  child: EmptyState.hint(
                    icon: Icons.receipt_long_outlined,
                    title: l10n.reportLargestEmptyTitle,
                    description: l10n.reportLargestEmptyDescription,
                  ),
                )
              : Column(
                  children: <Widget>[
                    for (
                      int index = 0;
                      index < expenses.length;
                      index++
                    ) ...<Widget>[
                      _LargestExpenseRow(
                        expense: expenses[index],
                        onTap: () => onTap(expenses[index].transaction.id),
                      ),
                      if (index < expenses.length - 1)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SaldovoSpacing.sm,
                          ),
                          child: Divider(height: 1, color: colors.line),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _LargestExpenseRow extends StatelessWidget {
  const _LargestExpenseRow({required this.expense, required this.onTap});

  final LargestExpense expense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final Transaction transaction = expense.transaction;
    final String id = transaction.id;
    final String dateText = reportDayMonthShort(transaction.occurredAt);
    final String categoryName =
        expense.category?.name ?? l10n.captureWithoutCategory;
    final String amountText = AppFormats.currencyCents(
      -transaction.amountCents,
    );
    final String semanticsLabel = <String>[
      dateText,
      transaction.title,
      categoryName,
      AppFormats.semanticCurrencyCents(-transaction.amountCents),
    ].join(', ');
    final bool largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    final Widget date = SizedBox(
      width: 42,
      child: Text(
        dateText,
        key: ValueKey<String>('report-largest-date-$id'),
        style: SaldovoTypography.label.copyWith(color: colors.muted),
      ),
    );
    final Widget title = Text(
      transaction.title,
      maxLines: largeText ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
    );
    final Widget category = Text(
      categoryName,
      key: ValueKey<String>('report-largest-category-$id'),
      maxLines: largeText ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
    );
    final Widget amount = Text(
      amountText,
      key: ValueKey<String>('report-largest-amount-$id'),
      style: SaldovoTypography.amount.copyWith(color: colors.negative),
    );
    return AppTappable(
      key: ValueKey<String>('report-largest-$id'),
      semanticsLabel: semanticsLabel,
      excludeSemantics: true,
      borderRadius: BorderRadius.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.sm,
          vertical: SaldovoSpacing.sm,
        ),
        child: largeText
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  date,
                  const SizedBox(width: SaldovoSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        title,
                        const SizedBox(height: 2),
                        category,
                        const SizedBox(height: SaldovoSpacing.xxs),
                        amount,
                      ],
                    ),
                  ),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  date,
                  const SizedBox(width: SaldovoSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        title,
                        const SizedBox(height: 2),
                        category,
                      ],
                    ),
                  ),
                  const SizedBox(width: SaldovoSpacing.xs),
                  amount,
                ],
              ),
      ),
    );
  }
}

class _MonthlyReportSkeleton extends StatelessWidget {
  const _MonthlyReportSkeleton();

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    Widget card({required double height}) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.card),
          border: Border.all(color: colors.line),
        ),
        padding: const EdgeInsets.all(SaldovoSpacing.md),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SkeletonBox(width: 110, height: 10),
            SizedBox(height: SaldovoSpacing.sm),
            SkeletonBox(width: 180, height: 26),
            SizedBox(height: SaldovoSpacing.sm),
            SkeletonBox(width: 140, height: 10),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      key: const ValueKey<String>('report-skeleton'),
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.xs,
        SaldovoSpacing.md,
        SaldovoSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Row(
            children: <Widget>[
              SkeletonBox(
                width: SaldovoSizes.minTouchTarget,
                height: SaldovoSizes.minTouchTarget,
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
              SizedBox(width: SaldovoSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SkeletonBox(width: 150, height: 10),
                    SizedBox(height: SaldovoSpacing.xs),
                    SkeletonBox(width: 180, height: 22),
                  ],
                ),
              ),
              SizedBox(width: SaldovoSpacing.xs),
              SkeletonBox(
                width: SaldovoSizes.minTouchTarget,
                height: SaldovoSizes.minTouchTarget,
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
            ],
          ),
          const SizedBox(height: SaldovoSpacing.md),
          card(height: 180),
          const SizedBox(height: SaldovoSpacing.lg),
          card(height: 160),
          const SizedBox(height: SaldovoSpacing.lg),
          card(height: 150),
          const SizedBox(height: SaldovoSpacing.lg),
          card(height: 230),
        ],
      ),
    );
  }
}
