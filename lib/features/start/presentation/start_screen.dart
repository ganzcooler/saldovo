import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/router/shell_tab.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_presentation.dart';
import '../../accounts/presentation/account_queries.dart';
import '../domain/start_overview.dart';
import 'start_overview_provider.dart';

/// Start tab: active account overview and net worth skeleton for ticket 03.
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  Future<void> _openAccountForm(BuildContext context) async {
    await const AccountCreateRoute().push<Account>(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<StartOverview> overview = ref.watch(startOverviewProvider);
    return AppScreenScaffold(
      title: l10n.tabStart,
      shellTab: ShellTab.start,
      child: overview.when(
        loading: () => const DelayedSkeleton(
          child: Column(
            children: <Widget>[
              SizedBox(height: SaldovoSpacing.md),
              SkeletonRow(),
              SkeletonRow(),
            ],
          ),
        ),
        error: (Object error, StackTrace stackTrace) => _StartLoadError(
          onRetry: () {
            ref.invalidate(allAccountsProvider);
            ref.invalidate(accountBalancesProvider);
            ref.invalidate(startOverviewProvider);
          },
        ),
        data: (StartOverview data) {
          if (!data.hasAccounts) {
            return EmptyState.full(
              icon: Icons.account_balance_outlined,
              title: l10n.startNoAccountsTitle,
              description: l10n.startNoAccountsDescription,
              primaryActionLabel: l10n.onboardingCreateAccount,
              onPrimaryAction: () => unawaited(_openAccountForm(context)),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.xs,
              SaldovoSpacing.md,
              SaldovoSpacing.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (data.activeAccounts.isNotEmpty) ...<Widget>[
                  _SectionHeading(text: l10n.startAccountsSection),
                  const SizedBox(height: SaldovoSpacing.xs),
                  _AccountsGrid(accounts: data.activeAccounts),
                  const SizedBox(height: SaldovoSpacing.lg),
                ] else ...<Widget>[
                  EmptyState.hint(
                    icon: Icons.account_balance_outlined,
                    title: l10n.startActiveAccountsEmpty,
                    description: l10n.startNoAccountsDescription,
                  ),
                  const SizedBox(height: SaldovoSpacing.sm),
                ],
                _NetWorthTile(cents: data.netWorthCents),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StartLoadError extends StatelessWidget {
  const _StartLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return EmptyState.full(
      icon: Icons.error_outline,
      title: l10n.startLoadError,
      description: l10n.errorUnexpected,
      primaryActionLabel: l10n.actionRetry,
      onPrimaryAction: onRetry,
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: SaldovoTypography.section.copyWith(
          color: context.saldovoColors.muted,
        ),
      ),
    );
  }
}

class _AccountsGrid extends StatelessWidget {
  const _AccountsGrid({required this.accounts});

  final List<AccountBalance> accounts;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double spacing = SaldovoSpacing.sm;
        final double width = (constraints.maxWidth - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: <Widget>[
            for (final AccountBalance item in accounts)
              SizedBox(
                width: width,
                child: _AccountCard(item: item),
              ),
          ],
        );
      },
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.item});

  final AccountBalance item;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String amount = AppFormats.currencyCents(item.balanceCents);
    return Semantics(
      container: true,
      label: '${item.account.name}, ${item.account.type.label(l10n)}, $amount',
      excludeSemantics: true,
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
              Text(
                amount,
                style: SaldovoTypography.amount.copyWith(color: colors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NetWorthTile extends StatelessWidget {
  const _NetWorthTile({required this.cents});

  final int cents;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String amount = AppFormats.currencyCents(cents);
    return Semantics(
      container: true,
      label: '${l10n.startNetWorthTitle}, $amount',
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
                style: SaldovoTypography.amountLarge.copyWith(
                  fontSize: 24,
                  color: colors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
