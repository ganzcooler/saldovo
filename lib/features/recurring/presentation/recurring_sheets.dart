import 'package:material_ui/material_ui.dart';

import '../../../core/domain/name_key.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/empty_state.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_presentation.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';

/// Active accounts plus the currently selected account when it is archived.
Future<String?> showRecurringAccountSheet({
  required BuildContext context,
  required String title,
  required List<Account> accounts,
  required String? selectedId,
  required String emptyTitle,
  required String emptyDescription,
  String? excludeAccountId,
  FocusNode? returnFocusTo,
}) {
  final AppLocalizations l10n = context.l10n;
  final List<Account> available = accounts
      .where(
        (Account account) =>
            account.id != excludeAccountId &&
            (account.archivedAt == null || account.id == selectedId),
      )
      .toList(growable: false);
  return showAppSheet<String>(
    context: context,
    title: title,
    returnFocusTo: returnFocusTo,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (available.isEmpty)
          EmptyState.compact(
            icon: Icons.account_balance_outlined,
            title: emptyTitle,
            description: emptyDescription,
          ),
        for (final Account account in available)
          AppTappable(
            key: ValueKey<String>('recurring-account-option-${account.id}'),
            semanticsLabel: <String>[
              account.name,
              account.type.label(l10n),
              if (account.archivedAt != null) l10n.accountsArchivedBadge,
            ].join(', '),
            selected: account.id == selectedId,
            excludeSemantics: true,
            borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
            onTap: () => Navigator.of(context).pop(account.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SaldovoSpacing.xs,
                vertical: SaldovoSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: SaldovoSizes.settingsIconContainer,
                    height: SaldovoSizes.settingsIconContainer,
                    decoration: BoxDecoration(
                      color: context.saldovoColors.surface2,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: AppIcon(
                      account.icon.iconData,
                      size: SaldovoSizes.iconSmall,
                      color: context.saldovoColors.primary,
                    ),
                  ),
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
                              account.name,
                              style: SaldovoTypography.rowTitle.copyWith(
                                color: context.saldovoColors.ink,
                              ),
                            ),
                            if (account.archivedAt != null)
                              const ArchivedBadge(),
                          ],
                        ),
                        const SizedBox(height: SaldovoSpacing.xxs),
                        Text(
                          account.type.label(l10n),
                          style: SaldovoTypography.rowDetail.copyWith(
                            color: context.saldovoColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (account.id == selectedId) ...<Widget>[
                    const SizedBox(width: SaldovoSpacing.xs),
                    AppIcon(
                      Icons.check,
                      size: SaldovoSizes.iconSmall,
                      color: context.saldovoColors.primary,
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// Active categories plus the currently selected archived category.
Future<RecurringCategorySelection?> showRecurringCategorySheet({
  required BuildContext context,
  required List<Category> categories,
  required String? selectedId,
  FocusNode? returnFocusTo,
}) {
  final AppLocalizations l10n = context.l10n;
  final List<Category> available =
      categories
          .where(
            (Category category) =>
                category.archivedAt == null || category.id == selectedId,
          )
          .toList(growable: false)
        ..sort((Category a, Category b) => compareGermanNames(a.name, b.name));
  return showAppSheet<RecurringCategorySelection>(
    context: context,
    title: l10n.captureCategorySheetTitle,
    returnFocusTo: returnFocusTo,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _CategoryOption(
          key: const ValueKey<String>('recurring-category-none'),
          title: l10n.captureWithoutCategory,
          subtitle: l10n.captureWithoutCategorySubtitle,
          selected: selectedId == null,
          onTap: () =>
              Navigator.of(context).pop(const RecurringCategorySelection(null)),
        ),
        for (final Category category in available)
          _CategoryOption(
            key: ValueKey<String>('recurring-category-option-${category.id}'),
            title: category.name,
            subtitle: l10n.captureCategorySubtitle,
            icon: category.icon,
            color: category.color,
            archived: category.archivedAt != null,
            selected: selectedId == category.id,
            onTap: () =>
                Navigator.of(context)
                    .pop(RecurringCategorySelection(category.id)),
          ),
      ],
    ),
  );
}

class RecurringCategorySelection {
  const RecurringCategorySelection(this.categoryId);

  final String? categoryId;
}

class _CategoryOption extends StatelessWidget {
  const _CategoryOption({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color,
    this.archived = false,
  });

  final String title;
  final String subtitle;
  final String? icon;
  final String? color;
  final bool archived;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final String semanticsLabel = <String>[
      title,
      if (archived) context.l10n.categoriesArchivedBadge,
      subtitle,
    ].join(', ');
    return AppTappable(
      semanticsLabel: semanticsLabel,
      selected: selected,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.xs,
          vertical: SaldovoSpacing.xs,
        ),
        child: Row(
          children: <Widget>[
            if (icon != null || color != null)
              CategoryAvatar(icon: icon, color: color)
            else
              Container(
                width: SaldovoSizes.settingsIconContainer,
                height: SaldovoSizes.settingsIconContainer,
                decoration: BoxDecoration(
                  color: colors.surface2,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: AppIcon(
                  Icons.label_off_outlined,
                  size: SaldovoSizes.iconSmall,
                  color: colors.muted,
                ),
              ),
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
                        title,
                        style: SaldovoTypography.rowTitle.copyWith(
                          color: colors.ink,
                        ),
                      ),
                      if (archived) const CategoryArchivedBadge(),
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
            if (selected) ...<Widget>[
              const SizedBox(width: SaldovoSpacing.xs),
              AppIcon(
                Icons.check,
                size: SaldovoSizes.iconSmall,
                color: colors.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Month chooser (1–12) for the schedule anchor.
Future<int?> showRecurringAnchorMonthSheet({
  required BuildContext context,
  required int selectedMonth,
  FocusNode? returnFocusTo,
}) {
  final AppLocalizations l10n = context.l10n;
  final SaldovoColors colors = context.saldovoColors;
  return showAppSheet<int>(
    context: context,
    title: l10n.recurringAnchorMonthLabel,
    returnFocusTo: returnFocusTo,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int month = 1; month <= 12; month++)
          AppTappable(
            key: ValueKey<String>('recurring-month-option-$month'),
            semanticsLabel: AppFormats.monthName(DateTime(2000, month, 1)),
            selected: month == selectedMonth,
            excludeSemantics: true,
            borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
            onTap: () => Navigator.of(context).pop(month),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SaldovoSpacing.xs,
                vertical: SaldovoSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      AppFormats.monthName(DateTime(2000, month, 1)),
                      style: SaldovoTypography.rowTitle.copyWith(
                        color: colors.ink,
                      ),
                    ),
                  ),
                  if (month == selectedMonth)
                    AppIcon(
                      Icons.check,
                      size: SaldovoSizes.iconSmall,
                      color: colors.primary,
                    ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

Future<bool> confirmRecurringSkip({
  required BuildContext context,
  required DateTime date,
}) async {
  final AppLocalizations l10n = context.l10n;
  final bool? confirmed = await showAppDialog<bool>(
    context: context,
    title: l10n.recurringSkipDialogTitle,
    content: Text(
      l10n.recurringSkipDialogBody(AppFormats.shortDate(date)),
      style: SaldovoTypography.body.copyWith(color: context.saldovoColors.ink),
    ),
    actions: <Widget>[
      Builder(
        builder: (BuildContext dialogContext) => TextButton(
          key: const ValueKey<String>('recurring-skip-cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.actionCancel),
        ),
      ),
      Builder(
        builder: (BuildContext dialogContext) => FilledButton(
          key: const ValueKey<String>('recurring-skip-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.recurringSkipConfirm),
        ),
      ),
    ],
  );
  return confirmed == true;
}

Future<bool> confirmRecurringDelete({required BuildContext context}) async {
  final AppLocalizations l10n = context.l10n;
  final bool? confirmed = await showAppDialog<bool>(
    context: context,
    title: l10n.recurringDeleteDialogTitle,
    content: Text(
      l10n.recurringDeleteDialogBody,
      style: SaldovoTypography.body.copyWith(color: context.saldovoColors.ink),
    ),
    actions: <Widget>[
      Builder(
        builder: (BuildContext dialogContext) => TextButton(
          key: const ValueKey<String>('recurring-delete-cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.actionCancel),
        ),
      ),
      Builder(
        builder: (BuildContext dialogContext) => FilledButton(
          key: const ValueKey<String>('recurring-delete-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.actionDelete),
        ),
      ),
    ],
  );
  return confirmed == true;
}
