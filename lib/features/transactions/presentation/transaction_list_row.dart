import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_presentation.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';
import '../domain/transaction.dart';
import 'transaction_presentation.dart';

class TransactionListRow extends StatelessWidget {
  const TransactionListRow({
    super.key,
    required this.transaction,
    required this.accountsById,
    required this.categoriesById,
    required this.balances,
    this.accountFilterId,
    this.onTap,
  });

  final Transaction transaction;
  final Map<String, Account> accountsById;
  final Map<String, Category> categoriesById;
  final Map<String, int> balances;
  final String? accountFilterId;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final bool isAdjustment = transaction.type == TransactionType.adjustment;
    final bool isTransfer = transaction.type == TransactionType.transfer;
    final bool isNormal =
        transaction.type == TransactionType.expense ||
        transaction.type == TransactionType.income;
    final Account? account = accountsById[transaction.accountId];
    final Account? target = transaction.targetAccountId == null
        ? null
        : accountsById[transaction.targetAccountId];
    final Category? category = transaction.categoryId == null
        ? null
        : categoriesById[transaction.categoryId];
    final bool archived = transactionHasArchivedReference(
      transaction,
      accountsById: accountsById,
      categoriesById: categoriesById,
    );
    final String subtitle = isTransfer
        ? '${account?.name ?? '—'} → ${target?.name ?? '—'}'
        : isNormal
        ? '${category?.name ?? l10n.captureWithoutCategory} · ${account?.name ?? '—'}'
        : account?.name ?? '—';
    final String amountText = transactionAmountText(transaction);
    final Color amountColor = transactionAmountColor(transaction, colors);
    final List<_BalanceLine> balanceLines = _balanceLines(l10n);
    final String semanticsLabel = <String>[
      transactionTypeLabel(transaction.type, l10n),
      transaction.title,
      subtitle,
      transactionSemanticAmount(transaction),
      for (final _BalanceLine line in balanceLines)
        '${line.label} ${AppFormats.semanticCurrencyCents(line.cents)}',
      if (isAdjustment) l10n.adjustmentBadge,
      if (archived) l10n.accountsArchivedBadge,
    ].join(', ');

    return AppTappable(
      semanticsLabel: semanticsLabel,
      excludeSemantics: true,
      borderRadius: BorderRadius.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _RowIcon(transaction: transaction, category: category),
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
                      if (isAdjustment)
                        _SmallBadge(
                          label: l10n.adjustmentBadge,
                          background: colors.accentSoft,
                          foreground: colors.accentText,
                        ),
                      if (archived) const ArchivedBadge(),
                    ],
                  ),
                  const SizedBox(height: SaldovoSpacing.xxs),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      amountText,
                      style: SaldovoTypography.amount.copyWith(
                        color: amountColor,
                      ),
                    ),
                  ),
                  for (final _BalanceLine line in balanceLines) ...<Widget>[
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${line.label} ${AppFormats.currencyCents(line.cents)}',
                        style: SaldovoTypography.rowDetail.copyWith(
                          color: colors.muted,
                          fontFeatures: SaldovoTypography.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_BalanceLine> _balanceLines(AppLocalizations l10n) {
    if (accountFilterId != null) {
      final int? filtered = balances[accountFilterId];
      if (filtered == null) {
        return const <_BalanceLine>[];
      }
      return <_BalanceLine>[
        _BalanceLine(label: l10n.transactionsBalance, cents: filtered),
      ];
    }
    if (transaction.type == TransactionType.transfer) {
      final int? source = balances[transaction.accountId];
      final String? targetId = transaction.targetAccountId;
      final int? target = targetId == null ? null : balances[targetId];
      return <_BalanceLine>[
        if (source != null)
          _BalanceLine(label: l10n.transactionsBalanceSource, cents: source),
        if (target != null)
          _BalanceLine(label: l10n.transactionsBalanceTarget, cents: target),
      ];
    }
    final int? own = balances[transaction.accountId];
    if (own == null) {
      return const <_BalanceLine>[];
    }
    return <_BalanceLine>[
      _BalanceLine(label: l10n.transactionsBalance, cents: own),
    ];
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon({required this.transaction, required this.category});

  final Transaction transaction;
  final Category? category;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final bool isAdjustment = transaction.type == TransactionType.adjustment;
    final bool isTransfer = transaction.type == TransactionType.transfer;
    final bool isCategory =
        transaction.type == TransactionType.expense ||
        transaction.type == TransactionType.income;
    final Color categoryColor = categoryColorValue(category?.color);
    final Color background = isAdjustment
        ? colors.accentSoft
        : isTransfer || !isCategory
        ? colors.surface2
        : categoryColor.withValues(alpha: 0.16);
    final Color foreground = isAdjustment
        ? colors.accentText
        : isTransfer || !isCategory
        ? colors.muted
        : categoryColor;
    final IconData iconData = isAdjustment
        ? Icons.balance_outlined
        : isTransfer
        ? Icons.swap_horiz
        : categoryIconData(category?.icon);
    return Container(
      width: SaldovoSizes.settingsIconContainer,
      height: SaldovoSizes.settingsIconContainer,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: AppIcon(iconData, size: SaldovoSizes.iconSmall, color: foreground),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  const _SmallBadge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SaldovoRadii.pill),
      ),
      child: Text(
        label,
        style: SaldovoTypography.label.copyWith(color: foreground),
      ),
    );
  }
}

class _BalanceLine {
  const _BalanceLine({required this.label, required this.cents});

  final String label;
  final int cents;
}
