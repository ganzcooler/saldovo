import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import '../domain/transaction.dart';
import 'transaction_presentation.dart';
import 'transaction_visuals.dart';

class TransactionListRow extends StatelessWidget {
  const TransactionListRow({
    super.key,
    required this.transaction,
    required this.accountsById,
    required this.categoriesById,
    required this.balances,
    this.accountFilterId,
    this.focusNode,
    this.onTap,
  });

  final Transaction transaction;
  final Map<String, Account> accountsById;
  final Map<String, Category> categoriesById;
  final Map<String, int> balances;
  final String? accountFilterId;
  final FocusNode? focusNode;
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
    final bool isRecurring = transaction.recurringRuleId != null;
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
      if (isRecurring) l10n.recurringTransactionBadge,
      if (archived) l10n.accountsArchivedBadge,
    ].join(', ');

    return AppTappable(
      semanticsLabel: semanticsLabel,
      excludeSemantics: true,
      borderRadius: BorderRadius.zero,
      focusNode: focusNode,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                      if (isRecurring) const TransactionBadge.recurring(),
                      if (archived) const TransactionBadge.archived(),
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

class _BalanceLine {
  const _BalanceLine({required this.label, required this.cents});

  final String label;
  final int cents;
}
