import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/router/shell_tab.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/app_clock.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_presentation.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../budgets/presentation/budget_queries.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';
import '../../categories/presentation/category_queries.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/presentation/transaction_actions.dart';
import '../../transactions/presentation/transaction_presentation.dart';
import '../../transactions/presentation/transaction_visuals.dart';
import '../domain/start_overview.dart';
import 'start_formatting.dart';
import 'start_overview_provider.dart';

/// Start tab: honest snapshot of the running month.
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key, this.clock});

  /// Optional clock override for widget tests; defaults to [appClockProvider].
  final DateTime Function()? clock;

  Future<void> _openAccountForm(BuildContext context) async {
    await const AccountCreateRoute().push<Account>(context);
  }

  Future<void> _openCapture(BuildContext context) async {
    await const CaptureRoute().push<void>(context);
  }

  void _openAllTransactions(BuildContext context) {
    TransactionsRoute.all().go(context);
  }

  void _openCategoryTransactions(
    BuildContext context, {
    required String categoryId,
    required DateTime month,
  }) {
    TransactionsRoute.categoryMonth(
      categoryId: categoryId,
      month: month,
    ).go(context);
  }

  Future<void> _openRecent(
    BuildContext context,
    WidgetRef ref,
    Transaction transaction,
  ) async {
    await openTransactionDetailFlow(
      context: context,
      ref: ref,
      transaction: transaction,
      clock: clock ?? ref.read(appClockProvider),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final DateTime Function() clock = this.clock ?? ref.watch(appClockProvider);
    final DateTime today = WallClock.dateOnly(clock());
    final String dateKey = WallClock.formatDate(today);
    final AsyncValue<StartOverview> overview = ref.watch(
      startOverviewProvider(dateKey),
    );
    return AppScreenScaffold(
      title: l10n.tabStart,
      shellTab: ShellTab.start,
      child: overview.when(
        loading: () => const DelayedSkeleton(child: _StartSkeleton()),
        error: (Object error, StackTrace stackTrace) => ScreenErrorState(
          title: l10n.startLoadError,
          description: l10n.errorUnexpected,
          onRetry: () {
            final String month = WallClock.formatMonth(today);
            ref.invalidate(allAccountsProvider);
            ref.invalidate(accountBalancesProvider);
            ref.invalidate(allCategoriesProvider);
            ref.invalidate(activeCategoriesProvider);
            ref.invalidate(budgetManagementDataProvider(month));
            ref.invalidate(startOverviewProvider(dateKey));
          },
        ),
        data: (StartOverview data) => _StartContent(
          data: data,
          today: today,
          onOpenAccount: (Account account) => unawaited(
            AccountDetailRoute(accountId: account.id).push<void>(context),
          ),
          onOpenAccountForm: () => unawaited(_openAccountForm(context)),
          onOpenCategory: (String categoryId) => _openCategoryTransactions(
            context,
            categoryId: categoryId,
            month: DateTime(today.year, today.month, 1),
          ),
          onOpenAllTransactions: () => _openAllTransactions(context),
          onOpenCapture: () => unawaited(_openCapture(context)),
          onOpenRecent: (Transaction transaction) =>
              unawaited(_openRecent(context, ref, transaction)),
        ),
      ),
    );
  }
}

class _StartContent extends StatelessWidget {
  const _StartContent({
    required this.data,
    required this.today,
    required this.onOpenAccount,
    required this.onOpenAccountForm,
    required this.onOpenCategory,
    required this.onOpenAllTransactions,
    required this.onOpenCapture,
    required this.onOpenRecent,
  });

  final StartOverview data;
  final DateTime today;
  final ValueChanged<Account> onOpenAccount;
  final VoidCallback onOpenAccountForm;
  final ValueChanged<String> onOpenCategory;
  final VoidCallback onOpenAllTransactions;
  final VoidCallback onOpenCapture;
  final ValueChanged<Transaction> onOpenRecent;

  @override
  Widget build(BuildContext context) {
    final StartMonthWindow window = startMonthWindow(today);
    final List<Widget> children = <Widget>[
      _StartHeader(today: today),
      const SizedBox(height: SaldovoSpacing.sm),
    ];
    if (!data.hasAccounts) {
      children.add(
        _NoAccountsHero(today: today, onOpenAccountForm: onOpenAccountForm),
      );
    } else {
      children.addAll(<Widget>[
        _HeroCard(data: data, today: today, window: window),
        const SizedBox(height: SaldovoSpacing.lg),
        _AccountsSection(data: data, onOpenAccount: onOpenAccount),
        const SizedBox(height: SaldovoSpacing.lg),
        _CategoriesSection(
          data: data,
          window: window,
          onOpenCategory: onOpenCategory,
          onOpenAll: onOpenAllTransactions,
          onOpenCapture: onOpenCapture,
        ),
        const SizedBox(height: SaldovoSpacing.lg),
        _RecentSection(
          data: data,
          today: today,
          onOpenRecent: onOpenRecent,
          onOpenAll: onOpenAllTransactions,
          onOpenCapture: onOpenCapture,
        ),
        const SizedBox(height: SaldovoSpacing.lg),
        _NetWorthTile(data: data, today: today),
      ]);
    }
    return SingleChildScrollView(
      key: const ValueKey<String>('start-scroll'),
      padding: const EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.xs,
        SaldovoSpacing.md,
        SaldovoSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _StartHeader extends StatelessWidget {
  const _StartHeader({required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Row(
      key: const ValueKey<String>('start-header'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.startRunningMonth,
                style: SaldovoTypography.label.copyWith(color: colors.muted),
              ),
              const SizedBox(height: 2),
              Semantics(
                header: true,
                child: Text(
                  AppFormats.monthYear(today),
                  key: const ValueKey<String>('start-month-title'),
                  style: SaldovoTypography.screenTitle.copyWith(
                    color: colors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: SaldovoSpacing.sm),
        Container(
          key: const ValueKey<String>('start-local-badge'),
          padding: const EdgeInsets.symmetric(
            horizontal: SaldovoSpacing.sm,
            vertical: SaldovoSpacing.xs,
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
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: colors.positive,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: SaldovoSpacing.xxs),
              Text(
                l10n.startLocalBadge,
                style: SaldovoTypography.label.copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NoAccountsHero extends StatelessWidget {
  const _NoAccountsHero({required this.today, required this.onOpenAccountForm});

  final DateTime today;
  final VoidCallback onOpenAccountForm;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String monthName = AppFormats.monthName(today);
    return Container(
      key: const ValueKey<String>('start-hero'),
      padding: const EdgeInsets.all(SaldovoSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.startHeroMonth(monthName),
            style: SaldovoTypography.label.copyWith(color: colors.muted),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          Text(
            AppFormats.currencyCents(0),
            key: const ValueKey<String>('start-hero-amount'),
            style: SaldovoTypography.hero.copyWith(color: colors.faint),
          ),
          const SizedBox(height: SaldovoSpacing.xs),
          Text(
            l10n.startNoAccountsTitle,
            style: SaldovoTypography.title.copyWith(color: colors.ink),
          ),
          const SizedBox(height: SaldovoSpacing.xxs),
          Text(
            l10n.startNoAccountsDescription,
            style: SaldovoTypography.body.copyWith(color: colors.muted),
          ),
          const SizedBox(height: SaldovoSpacing.md),
          FilledButton(
            onPressed: onOpenAccountForm,
            child: Text(l10n.onboardingCreateAccount),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.data,
    required this.today,
    required this.window,
  });

  final StartOverview data;
  final DateTime today;
  final StartMonthWindow window;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String monthName = AppFormats.monthName(today);
    final bool phaseB = data.hasIncome;
    final String amountText = phaseB
        ? startSignedCurrencyText(data.cashflowCents)
        : AppFormats.currencyCents(data.expenseCents);
    final Color amountColor = phaseB
        ? data.cashflowCents > 0
              ? colors.primary
              : data.cashflowCents < 0
              ? colors.negative
              : colors.ink
        : colors.ink;
    final String metaText;
    if (phaseB) {
      metaText = l10n.startHeroCashflowMeta(
        startComparisonText(
          currentCents: data.cashflowCents,
          previousCents: data.previousCashflowCents,
          l10n: l10n,
        ),
        startPeriodLabel(window),
        l10n.startSavingsRate(
          startSavingsRateValue(
            cashflowCents: data.cashflowCents,
            incomeCents: data.incomeCents,
            l10n: l10n,
          ),
        ),
      );
    } else if (!data.hasMonthTransactions) {
      metaText = l10n.startNoBookingsInMonth(monthName);
    } else {
      metaText = l10n.startIncomeNotYetRecordedStand(
        AppFormats.dayMonth(today),
      );
    }
    final String incomeComparison = phaseB
        ? startComparisonText(
            currentCents: data.incomeCents,
            previousCents: data.previousIncomeCents,
            l10n: l10n,
          )
        : l10n.startNoIncomeYet;
    final String expenseComparison = startComparisonText(
      currentCents: data.expenseCents,
      previousCents: data.previousExpenseCents,
      l10n: l10n,
    );
    final String incomeText = phaseB
        ? startSignedCurrencyText(data.incomeCents)
        : AppFormats.currencyCents(0);
    final String expenseText = data.expenseCents > 0
        ? AppFormats.currencyCents(-data.expenseCents)
        : AppFormats.currencyCents(0);
    final double incomeFraction = phaseB ? 1 : 0;
    final int expenseBase = phaseB
        ? data.incomeCents
        : data.expenseCents > 0
        ? data.expenseCents
        : 1;
    final double expenseFraction = data.expenseCents <= 0
        ? 0
        : (data.expenseCents / expenseBase).clamp(0.0, 1.0);
    final String semanticsLabel = <String>[
      l10n.startHeroMonth(monthName),
      if (phaseB) l10n.startBadgeCashflow else l10n.startBadgeExpenses,
      AppFormats.semanticCurrencyCents(
        phaseB ? data.cashflowCents : data.expenseCents,
      ),
      metaText,
    ].join(', ');
    return Semantics(
      container: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Container(
        key: const ValueKey<String>('start-hero'),
        padding: const EdgeInsets.all(SaldovoSpacing.md),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.card),
          border: Border.all(color: colors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.startHeroMonth(monthName),
                        style: SaldovoTypography.label.copyWith(
                          color: colors.muted,
                        ),
                      ),
                      const SizedBox(height: SaldovoSpacing.xs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          amountText,
                          key: const ValueKey<String>('start-hero-amount'),
                          style: SaldovoTypography.hero.copyWith(
                            color: amountColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SaldovoSpacing.sm),
                _HeroBadge(
                  label: phaseB
                      ? l10n.startBadgeCashflow
                      : l10n.startBadgeExpenses,
                  expense: !phaseB,
                ),
              ],
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            Text(
              metaText,
              key: const ValueKey<String>('start-hero-meta'),
              style: SaldovoTypography.rowDetail.copyWith(
                color: colors.muted,
                fontFeatures: SaldovoTypography.tabularFigures,
              ),
            ),
            if (data.hasMonthTransactions) ...<Widget>[
              const SizedBox(height: SaldovoSpacing.sm),
              Divider(height: 1, color: colors.line),
              const SizedBox(height: SaldovoSpacing.sm),
              _FlowLine(
                label: l10n.startIncomeLabel,
                value: incomeText,
                comparison: incomeComparison,
                valueColor: phaseB ? colors.positive : colors.ink,
              ),
              const SizedBox(height: SaldovoSpacing.xs),
              _ProgressBar(
                key: const ValueKey<String>('start-hero-income-bar'),
                value: incomeFraction,
                color: colors.positive,
                label: l10n.startIncomeLabel,
              ),
              const SizedBox(height: SaldovoSpacing.sm),
              _FlowLine(
                label: l10n.startExpensesLabel,
                value: expenseText,
                comparison: expenseComparison,
              ),
              const SizedBox(height: SaldovoSpacing.xs),
              _ProgressBar(
                key: const ValueKey<String>('start-hero-expense-bar'),
                value: expenseFraction,
                color: colors.accent,
                label: l10n.startExpensesLabel,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.label, required this.expense});

  final String label;
  final bool expense;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Container(
      key: const ValueKey<String>('start-hero-badge'),
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.xs,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: expense ? colors.accentSoft : colors.primarySoft,
        borderRadius: BorderRadius.circular(SaldovoRadii.pill),
      ),
      child: Text(
        label,
        style: SaldovoTypography.label.copyWith(
          color: expense ? colors.accentText : colors.primary,
        ),
      ),
    );
  }
}

class _FlowLine extends StatelessWidget {
  const _FlowLine({
    required this.label,
    required this.value,
    required this.comparison,
    this.valueColor,
  });

  final String label;
  final String value;
  final String comparison;
  final Color? valueColor;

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
                  style: SaldovoTypography.amount.copyWith(
                    color: valueColor ?? colors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                comparison,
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

class _AccountsSection extends StatelessWidget {
  const _AccountsSection({required this.data, required this.onOpenAccount});

  final StartOverview data;
  final ValueChanged<Account> onOpenAccount;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Column(
      key: const ValueKey<String>('start-accounts-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            l10n.startAccountsSection,
            style: SaldovoTypography.title.copyWith(color: colors.ink),
          ),
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        if (data.activeAccounts.isEmpty)
          EmptyState.hint(
            icon: Icons.account_balance_outlined,
            title: l10n.startActiveAccountsEmpty,
            description: l10n.startActiveAccountsEmptyDescription,
          )
        else
          _AccountsGrid(
            accounts: data.activeAccounts,
            onOpenAccount: onOpenAccount,
          ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    required this.onAll,
    required this.allKey,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onAll;
  final Key allKey;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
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
              if (subtitle case final String text) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  text,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: SaldovoSpacing.xs),
        TextButton(
          key: allKey,
          onPressed: onAll,
          style: TextButton.styleFrom(
            minimumSize: const Size(
              SaldovoSizes.minTouchTarget,
              SaldovoSizes.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.xs),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(l10n.startAll),
        ),
      ],
    );
  }
}

class _AccountsGrid extends StatelessWidget {
  const _AccountsGrid({required this.accounts, required this.onOpenAccount});

  final List<AccountBalance> accounts;
  final ValueChanged<Account> onOpenAccount;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double spacing = SaldovoSpacing.sm;
        const double minCardWidth = 140;
        final int columns =
            ((constraints.maxWidth + spacing) / (minCardWidth + spacing))
                .floor()
                .clamp(1, 4);
        final double rawWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        // Shave off rounding noise so the computed columns always fit on one
        // run instead of wrapping due to floating-point multiplication.
        final double width = math.max(0, rawWidth - 1e-6);
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: <Widget>[
            for (final AccountBalance item in accounts)
              SizedBox(
                width: width,
                child: _AccountCard(
                  item: item,
                  onTap: () => onOpenAccount(item.account),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.item, required this.onTap});

  final AccountBalance item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String amount = AppFormats.currencyCents(item.balanceCents);
    final Color amountColor = item.balanceCents < 0
        ? colors.negative
        : colors.ink;
    return AppTappable(
      key: ValueKey<String>('start-account-${item.account.id}'),
      semanticsLabel:
          '${item.account.name}, ${item.account.type.label(l10n)}, '
          '${AppFormats.semanticCurrencyCents(item.balanceCents)}',
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.card),
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.card),
          border: Border.all(color: colors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(SaldovoSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: SaldovoSizes.settingsIconContainer,
                height: SaldovoSizes.settingsIconContainer,
                decoration: BoxDecoration(
                  color: colors.primarySoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: AppIcon(
                  item.account.icon.iconData,
                  size: SaldovoSizes.iconSmall,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: SaldovoSpacing.xs),
              Text(
                item.account.name,
                style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
              ),
              const SizedBox(height: SaldovoSpacing.xxs),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  amount,
                  style: SaldovoTypography.amountLarge.copyWith(
                    color: amountColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoriesSection extends StatelessWidget {
  const _CategoriesSection({
    required this.data,
    required this.window,
    required this.onOpenCategory,
    required this.onOpenAll,
    required this.onOpenCapture,
  });

  final StartOverview data;
  final StartMonthWindow window;
  final ValueChanged<String> onOpenCategory;
  final VoidCallback onOpenAll;
  final VoidCallback onOpenCapture;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Column(
      key: const ValueKey<String>('start-categories-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionHeader(
          title: l10n.categoriesTitle,
          subtitle: l10n.startCategoriesSubtitle(startPeriodLabel(window)),
          onAll: onOpenAll,
          allKey: const ValueKey<String>('start-categories-all'),
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        if (data.categoryRows.isEmpty)
          _InlineCard(
            child: EmptyState.compact(
              icon: Icons.donut_large_outlined,
              title: l10n.startCategoriesEmptyTitle,
              description: l10n.startCategoriesEmptyDescription,
              primaryActionLabel: l10n.startCategoriesEmptyAction,
              onPrimaryAction: onOpenCapture,
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: context.saldovoColors.surface,
              borderRadius: BorderRadius.circular(SaldovoRadii.card),
              border: Border.all(color: context.saldovoColors.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: <Widget>[
                for (int index = 0; index < data.categoryRows.length; index++)
                  _CategoryRow(
                    row: data.categoryRows[index],
                    rank: index + 1,
                    maxActualCents: data.categoryMaxActualCents,
                    showDivider: index < data.categoryRows.length - 1,
                    onTap: () =>
                        onOpenCategory(data.categoryRows[index].category.id),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _InlineCard extends StatelessWidget {
  const _InlineCard({required this.child});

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

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.row,
    required this.rank,
    required this.maxActualCents,
    required this.showDivider,
    required this.onTap,
  });

  final StartCategoryRow row;
  final int rank;
  final int maxActualCents;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final Category category = row.category;
    final bool archived = category.archivedAt != null;
    final bool over = row.isOverBudget;
    final Color budgetColor = over ? colors.accentText : colors.primary;
    final Color barColor = row.hasBudget
        ? over
              ? colors.accent
              : colors.primary
        : categoryColorValue(category.color);
    final double barValue = row.hasBudget
        ? row.budgetBarFraction
        : row.relativeBarFraction(maxActualCents);
    final String actualText = AppFormats.currencyCents(row.actualCents);
    final String comparisonText = startComparisonText(
      currentCents: row.actualCents,
      previousCents: row.previousCents,
      l10n: l10n,
    );
    final String? budgetText = row.budgetCents == null
        ? null
        : AppFormats.currencyCents(row.budgetCents!);
    final String? percentText = row.hasBudget
        ? AppFormats.percentInt(row.percent)
        : null;
    final String? remainingText = row.hasBudget
        ? over
              ? l10n.startBudgetOver(
                  AppFormats.currencyCents(row.remainingCents.abs()),
                )
              : l10n.startBudgetRemaining(
                  AppFormats.currencyCents(row.remainingCents),
                )
        : null;
    final String semanticsLabel = <String>[
      category.name,
      if (archived) l10n.categoriesArchivedBadge,
      actualText,
      comparisonText,
      if (row.hasBudget)
        '${l10n.budgetsBudgetLabel} ${AppFormats.semanticCurrencyCents(row.budgetCents!)}',
      ?percentText,
      ?remainingText,
    ].join(', ');
    final String progressValue = row.hasBudget
        ? percentText!
        : AppFormats.percent(
            row.relativeBarFraction(maxActualCents),
            fractionDigits: 0,
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppTappable(
          key: ValueKey<String>('start-category-${category.id}'),
          semanticsLabel: semanticsLabel,
          excludeSemantics: true,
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
                SizedBox(
                  width: 22,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      rank.toString().padLeft(2, '0'),
                      style: SaldovoTypography.label.copyWith(
                        color: colors.faint,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.start,
                        spacing: SaldovoSpacing.xs,
                        runSpacing: SaldovoSpacing.xxs,
                        children: <Widget>[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              CategoryNameWithBadge(
                                name: category.name,
                                archived: archived,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                comparisonText,
                                key: ValueKey<String>(
                                  'start-category-comparison-${category.id}',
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
                          Text(
                            actualText,
                            style: SaldovoTypography.amountSmall.copyWith(
                              color: colors.ink,
                            ),
                          ),
                        ],
                      ),
                      if (row.hasBudget) ...<Widget>[
                        const SizedBox(height: SaldovoSpacing.xs),
                        Wrap(
                          spacing: SaldovoSpacing.xxs,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              l10n.budgetsBudgetLabel,
                              style: SaldovoTypography.rowDetail.copyWith(
                                color: colors.muted,
                              ),
                            ),
                            Text(
                              budgetText!,
                              key: ValueKey<String>(
                                'start-budget-amount-${category.id}',
                              ),
                              style: SaldovoTypography.rowDetail.copyWith(
                                color: colors.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: SaldovoSpacing.xs,
                          runSpacing: 2,
                          children: <Widget>[
                            Text(
                              percentText!,
                              key: ValueKey<String>(
                                'start-budget-percent-${category.id}',
                              ),
                              style: SaldovoTypography.amountSmall.copyWith(
                                color: budgetColor,
                              ),
                            ),
                            Text(
                              remainingText!,
                              key: ValueKey<String>(
                                'start-budget-remaining-${category.id}',
                              ),
                              textAlign: TextAlign.end,
                              style: SaldovoTypography.rowDetail.copyWith(
                                color: budgetColor,
                                fontFeatures: SaldovoTypography.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: SaldovoSpacing.xs),
                      Semantics(
                        key: ValueKey<String>(
                          'start-category-progress-${category.id}',
                        ),
                        container: true,
                        role: SemanticsRole.progressBar,
                        label: row.hasBudget
                            ? l10n.budgetsProgressLabel
                            : l10n.startExpensesLabel,
                        value: progressValue,
                        minValue: '0',
                        maxValue: '100',
                        child: ExcludeSemantics(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              SaldovoSizes.progressRadius,
                            ),
                            child: LinearProgressIndicator(
                              key: ValueKey<String>(
                                'start-category-bar-${category.id}',
                              ),
                              value: barValue,
                              minHeight: row.hasBudget ? 5 : 3,
                              backgroundColor: colors.surface2,
                              color: barColor,
                            ),
                          ),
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

class _RecentSection extends StatelessWidget {
  const _RecentSection({
    required this.data,
    required this.today,
    required this.onOpenRecent,
    required this.onOpenAll,
    required this.onOpenCapture,
  });

  final StartOverview data;
  final DateTime today;
  final ValueChanged<Transaction> onOpenRecent;
  final VoidCallback onOpenAll;
  final VoidCallback onOpenCapture;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Map<String, Account> accountsById = <String, Account>{
      for (final Account account in data.allAccounts) account.id: account,
    };
    final Map<String, Category> categoriesById = <String, Category>{
      for (final Category category in data.allCategories) category.id: category,
    };
    return Column(
      key: const ValueKey<String>('start-recent-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionHeader(
          title: l10n.startRecentTitle,
          onAll: onOpenAll,
          allKey: const ValueKey<String>('start-recent-all'),
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        if (data.recentTransactions.isEmpty)
          _InlineCard(
            child: EmptyState.compact(
              icon: Icons.receipt_long_outlined,
              title: l10n.startRecentEmptyTitle,
              description: l10n.startRecentEmptyDescription,
              primaryActionLabel: l10n.transactionsCreateFirst,
              onPrimaryAction: onOpenCapture,
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: context.saldovoColors.surface,
              borderRadius: BorderRadius.circular(SaldovoRadii.card),
              border: Border.all(color: context.saldovoColors.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: <Widget>[
                for (
                  int index = 0;
                  index < data.recentTransactions.length;
                  index++
                )
                  _RecentTransactionRow(
                    transaction: data.recentTransactions[index],
                    dayLabel: _dayLabel(
                      context,
                      data.recentTransactions[index],
                      today,
                    ),
                    accountName:
                        accountsById[data.recentTransactions[index].accountId]
                            ?.name,
                    targetAccountName:
                        accountsById[data
                                .recentTransactions[index]
                                .targetAccountId]
                            ?.name,
                    category:
                        categoriesById[data
                            .recentTransactions[index]
                            .categoryId],
                    showDivider: index < data.recentTransactions.length - 1,
                    onTap: () => onOpenRecent(data.recentTransactions[index]),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String _dayLabel(
    BuildContext context,
    Transaction transaction,
    DateTime today,
  ) {
    final AppLocalizations l10n = context.l10n;
    final DateTime? date = DateTime.tryParse(
      transaction.occurredAt.length >= 10
          ? transaction.occurredAt.substring(0, 10)
          : transaction.occurredAt,
    );
    if (date == null) {
      return transaction.occurredAt;
    }
    final DateTime day = WallClock.dateOnly(date);
    if (day == today) {
      return l10n.captureDateToday;
    }
    if (day == today.subtract(const Duration(days: 1))) {
      return l10n.captureDateYesterday;
    }
    return AppFormats.dayMonth(day);
  }
}

class _RecentTransactionRow extends StatelessWidget {
  const _RecentTransactionRow({
    required this.transaction,
    required this.dayLabel,
    required this.accountName,
    required this.targetAccountName,
    required this.category,
    required this.showDivider,
    required this.onTap,
  });

  final Transaction transaction;
  final String dayLabel;
  final String? accountName;
  final String? targetAccountName;
  final Category? category;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final bool isAdjustment = transaction.type == TransactionType.adjustment;
    final bool isTransfer = transaction.type == TransactionType.transfer;
    final String details = isTransfer
        ? '${accountName ?? '\u2014'} \u2192 ${targetAccountName ?? '\u2014'}'
        : isAdjustment
        ? accountName ?? '\u2014'
        : '${category?.name ?? l10n.captureWithoutCategory} \u00b7 '
              '${accountName ?? '\u2014'}';
    final String subtitle = '$dayLabel \u00b7 $details';
    final String amountText = transactionAmountText(transaction);
    final Color amountColor = transactionAmountColor(transaction, colors);
    final String semanticsLabel = <String>[
      transactionTypeLabel(transaction.type, l10n),
      transaction.title,
      subtitle,
      transactionSemanticAmount(transaction),
    ].join(', ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppTappable(
          key: ValueKey<String>('start-recent-${transaction.id}'),
          semanticsLabel: semanticsLabel,
          excludeSemantics: true,
          borderRadius: BorderRadius.zero,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SaldovoSpacing.sm,
              vertical: SaldovoSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                TransactionIcon(transaction: transaction, category: category),
                const SizedBox(width: SaldovoSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Wrap(
                        spacing: SaldovoSpacing.xs,
                        runSpacing: SaldovoSpacing.xxs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            transaction.title,
                            style: SaldovoTypography.rowTitle.copyWith(
                              color: colors.ink,
                            ),
                          ),
                          if (isAdjustment) const TransactionBadge.adjustment(),
                        ],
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
                const SizedBox(width: SaldovoSpacing.xs),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      amountText,
                      style: SaldovoTypography.amount.copyWith(
                        color: amountColor,
                      ),
                    ),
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

class _NetWorthTile extends StatelessWidget {
  const _NetWorthTile({required this.data, required this.today});

  final StartOverview data;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String amount = AppFormats.currencyCents(data.netWorthCents);
    final String deltaAmount = startSignedCurrencyText(data.wealthDeltaCents);
    final String deltaText = l10n.startNetWorthDelta(
      deltaAmount,
      AppFormats.monthName(today),
    );
    final Color deltaColor = data.wealthDeltaCents > 0
        ? colors.positive
        : data.wealthDeltaCents < 0
        ? colors.negative
        : colors.muted;
    return Semantics(
      key: const ValueKey<String>('start-net-worth'),
      container: true,
      label:
          '${l10n.startNetWorthTitle}, '
          '${AppFormats.semanticCurrencyCents(data.netWorthCents)}, '
          '${l10n.startNetWorthDelta(AppFormats.semanticCurrencyCents(data.wealthDeltaCents), AppFormats.monthName(today))}',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.card),
          border: Border.all(color: colors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(SaldovoSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.startNetWorthTitle.toUpperCase(),
                style: SaldovoTypography.section.copyWith(color: colors.muted),
              ),
              const SizedBox(height: SaldovoSpacing.xs),
              Text(
                amount,
                key: const ValueKey<String>('start-net-worth-amount'),
                style: SaldovoTypography.screenTitle.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: SaldovoTypography.tabularFigures,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: SaldovoSpacing.xxs),
              Text(
                deltaText,
                key: const ValueKey<String>('start-net-worth-delta'),
                style: SaldovoTypography.rowDetail.copyWith(
                  color: deltaColor,
                  fontFeatures: SaldovoTypography.tabularFigures,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    super.key,
    required this.value,
    required this.color,
    required this.label,
  });

  final double value;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final String valueText = AppFormats.percent(value, fractionDigits: 0);
    return Semantics(
      container: true,
      role: SemanticsRole.progressBar,
      label: label,
      value: valueText,
      minValue: '0',
      maxValue: '100',
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(SaldovoSizes.progressRadius),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 5,
            backgroundColor: colors.surface2,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _StartSkeleton extends StatelessWidget {
  const _StartSkeleton();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      key: ValueKey<String>('start-skeleton'),
      padding: EdgeInsets.fromLTRB(
        SaldovoSpacing.md,
        SaldovoSpacing.xs,
        SaldovoSpacing.md,
        SaldovoSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SkeletonBox(width: 110, height: 10),
                    SizedBox(height: SaldovoSpacing.xs),
                    SkeletonBox(width: 170, height: 24),
                  ],
                ),
              ),
              SkeletonBox(width: 64, height: 28),
            ],
          ),
          SizedBox(height: SaldovoSpacing.lg),
          SkeletonBox(
            height: 150,
            borderRadius: BorderRadius.all(Radius.circular(SaldovoRadii.card)),
          ),
          SizedBox(height: SaldovoSpacing.lg),
          SkeletonBox(width: 90, height: 16),
          SizedBox(height: SaldovoSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(child: SkeletonBox(height: 96)),
              SizedBox(width: SaldovoSpacing.sm),
              Expanded(child: SkeletonBox(height: 96)),
            ],
          ),
          SizedBox(height: SaldovoSpacing.lg),
          SkeletonBox(width: 130, height: 16),
          SizedBox(height: SaldovoSpacing.sm),
          SkeletonRow(showLeading: false),
          SkeletonRow(showLeading: false),
          SkeletonRow(showLeading: false),
          SizedBox(height: SaldovoSpacing.lg),
          SkeletonBox(width: 160, height: 16),
          SizedBox(height: SaldovoSpacing.sm),
          SkeletonRow(),
          SkeletonRow(),
          SizedBox(height: SaldovoSpacing.lg),
          SkeletonBox(height: 110),
        ],
      ),
    );
  }
}
