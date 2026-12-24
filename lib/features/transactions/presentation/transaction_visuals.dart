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

class TransactionBadge extends StatelessWidget {
  const TransactionBadge.adjustment({super.key}) : archived = false;

  const TransactionBadge.archived({super.key}) : archived = true;

  final bool archived;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final String text = archived
        ? context.l10n.accountsArchivedBadge
        : context.l10n.adjustmentBadge;
    final Color background = archived ? colors.surface2 : colors.accentSoft;
    final Color foreground = archived ? colors.muted : colors.accentText;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SaldovoRadii.pill),
        border: archived ? Border.all(color: colors.line) : null,
      ),
      child: Text(
        text,
        style: SaldovoTypography.label.copyWith(color: foreground),
      ),
    );
  }
}
