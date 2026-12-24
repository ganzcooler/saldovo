import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';
import '../domain/transaction.dart';

class TransactionIcon extends StatelessWidget {
  const TransactionIcon({
    super.key,
    required this.transaction,
    required this.category,
    this.size = SaldovoSizes.settingsIconContainer,
  });

  final Transaction transaction;
  final Category? category;
  final double size;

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
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: AppIcon(
        iconData,
        size: size >= SaldovoSizes.detailIcon
            ? SaldovoSizes.icon
            : SaldovoSizes.iconSmall,
        color: foreground,
      ),
    );
  }
}

enum _TransactionBadgeKind { adjustment, archived, recurring }

class TransactionBadge extends StatelessWidget {
  const TransactionBadge.adjustment({super.key})
    : _kind = _TransactionBadgeKind.adjustment;

  const TransactionBadge.archived({super.key})
    : _kind = _TransactionBadgeKind.archived;

  const TransactionBadge.recurring({super.key})
    : _kind = _TransactionBadgeKind.recurring;

  final _TransactionBadgeKind _kind;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final AppLocalizations l10n = context.l10n;
    final String text = switch (_kind) {
      _TransactionBadgeKind.adjustment => l10n.adjustmentBadge,
      _TransactionBadgeKind.archived => l10n.accountsArchivedBadge,
      _TransactionBadgeKind.recurring => l10n.recurringTransactionBadge,
    };
    final Color background = switch (_kind) {
      _TransactionBadgeKind.adjustment => colors.accentSoft,
      _TransactionBadgeKind.archived => colors.surface2,
      _TransactionBadgeKind.recurring => colors.primarySoft,
    };
    final Color foreground = switch (_kind) {
      _TransactionBadgeKind.adjustment => colors.accentText,
      _TransactionBadgeKind.archived => colors.muted,
      _TransactionBadgeKind.recurring => colors.primary,
    };
    final Widget label = Text(
      text,
      style: SaldovoTypography.label.copyWith(color: foreground),
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SaldovoRadii.pill),
        border: _kind == _TransactionBadgeKind.archived
            ? Border.all(color: colors.line)
            : null,
      ),
      child: _kind == _TransactionBadgeKind.recurring
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AppIcon(Icons.repeat, size: 12, color: foreground),
                const SizedBox(width: 2),
                label,
              ],
            )
          : label,
    );
  }
}
