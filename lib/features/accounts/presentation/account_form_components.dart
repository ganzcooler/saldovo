import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_tappable.dart';
import '../domain/account.dart';
import 'account_presentation.dart';

enum AccountSign {
  positive,
  negative;

  int apply(int absoluteCents) =>
      this == AccountSign.negative ? -absoluteCents : absoluteCents;
}

class AccountIconChooser extends StatelessWidget {
  const AccountIconChooser({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final AccountIcon selected;
  final ValueChanged<AccountIcon> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: SaldovoSpacing.xs,
      runSpacing: SaldovoSpacing.xs,
      children: <Widget>[
        for (final AccountIcon icon in AccountIcon.values)
          _IconChoice(
            icon: icon,
            selected: selected == icon,
            onTap: () => onSelected(icon),
          ),
      ],
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final AccountIcon icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String label = icon.label(l10n);
    return AppTappable(
      key: ValueKey<String>('account-icon-${icon.name}'),
      semanticsLabel: label,
      selected: selected,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
      onTap: onTap,
      child: Container(
        width: SaldovoSizes.minTouchTarget,
        height: SaldovoSizes.minTouchTarget,
        decoration: BoxDecoration(
          color: selected ? colors.primarySoft : colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
          border: Border.all(
            color: selected ? colors.primary : colors.line,
            width: selected ? 2 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: AppIcon(
          icon.iconData,
          size: SaldovoSizes.iconSmall,
          color: selected ? colors.primary : colors.muted,
        ),
      ),
    );
  }
}

class AccountSignToggle extends StatelessWidget {
  const AccountSignToggle({
    super.key,
    required this.sign,
    required this.onChanged,
    required this.semanticsLabel,
  });

  final AccountSign sign;
  final ValueChanged<AccountSign> onChanged;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    Widget option(AccountSign value, String glyph, String label) {
      final bool selected = sign == value;
      return AppTappable(
        key: ValueKey<String>('account-sign-${value.name}'),
        semanticsLabel: label,
        selected: selected,
        excludeSemantics: true,
        borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
        onTap: () => onChanged(value),
        child: Container(
          width: SaldovoSizes.minTouchTarget,
          height: SaldovoSizes.minTouchTarget,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.surface,
            borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
            border: Border.all(color: selected ? colors.primary : colors.line),
          ),
          child: Text(
            glyph,
            style: SaldovoTypography.amountLarge.copyWith(
              color: selected ? colors.onPrimary : colors.ink,
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: semanticsLabel,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            option(AccountSign.positive, '+', l10n.accountSignPositive),
            const SizedBox(width: 2),
            option(AccountSign.negative, '−', l10n.accountSignNegative),
          ],
        ),
      ),
    );
  }
}

class AccountInlineError extends StatelessWidget {
  const AccountInlineError({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon(
              Icons.error_outline,
              size: 16,
              color: colors.negative,
            ),
          ),
          const SizedBox(width: SaldovoSpacing.xxs),
          Expanded(
            child: Text(
              message,
              style: SaldovoTypography.rowDetail.copyWith(
                color: colors.negative,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
