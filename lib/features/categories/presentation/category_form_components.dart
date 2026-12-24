import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_tappable.dart';
import '../domain/category_palette.dart';
import 'category_presentation.dart';

class CategoryIconChooser extends StatelessWidget {
  const CategoryIconChooser({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: SaldovoSpacing.xs,
      runSpacing: SaldovoSpacing.xs,
      children: <Widget>[
        for (final CategoryIconOption option in categoryIconOptions)
          _IconChoice(
            option: option,
            selected: selected == option.id,
            onTap: () => onSelected(option.id),
          ),
      ],
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final CategoryIconOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return AppTappable(
      key: ValueKey<String>('category-icon-${option.id}'),
      semanticsLabel: option.label(l10n),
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
          option.icon,
          size: SaldovoSizes.iconSmall,
          color: selected ? colors.primary : colors.muted,
        ),
      ),
    );
  }
}

class CategoryColorChooser extends StatelessWidget {
  const CategoryColorChooser({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Wrap(
      spacing: SaldovoSpacing.xs,
      runSpacing: SaldovoSpacing.xs,
      children: <Widget>[
        for (int index = 0; index < CategoryPalette.colors.length; index++)
          KeyedSubtree(
            key: ValueKey<String>('category-color-$index'),
            child: _ColorChoice(
              key: ValueKey<String>(
                'category-color-${CategoryPalette.colors[index].substring(1)}',
              ),
              color: CategoryPalette.colors[index],
              label: categoryColorName(CategoryPalette.colors[index], l10n),
              selected: selected.toUpperCase() == CategoryPalette.colors[index],
              onTap: () => onSelected(CategoryPalette.colors[index]),
            ),
          ),
      ],
    );
  }
}

class _ColorChoice extends StatelessWidget {
  const _ColorChoice({
    super.key,
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return AppTappable(
      semanticsLabel: label,
      selected: selected,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.pill),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: SaldovoSizes.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.xs,
          vertical: SaldovoSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.pill),
          border: Border.all(
            color: selected ? colors.primary : colors.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: categoryColorValue(color),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: selected
                  ? const AppIcon(Icons.check, size: 16, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: SaldovoSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.ink,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryInlineError extends StatelessWidget {
  const CategoryInlineError({super.key, required this.message});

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
