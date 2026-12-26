import 'package:material_ui/material_ui.dart';

import '../../../core/domain/name_key.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/empty_state.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_presentation.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';

class CategorySelection {
  const CategorySelection(this.categoryId);

  final String? categoryId;
}

class AccountSheetResult {
  const AccountSheetResult.picked(this.accountId) : createNew = false;

  const AccountSheetResult.createNew() : accountId = null, createNew = true;

  final String? accountId;
  final bool createNew;
}

Future<CategorySelection?> showCaptureCategorySheet({
  required BuildContext context,
  required List<Category> categories,
  required String? selectedId,
  FocusNode? returnFocusTo,
}) {
  final List<Category> sorted = List<Category>.of(categories)
    ..sort((Category a, Category b) => compareGermanNames(a.name, b.name));
  return showAppSheet<CategorySelection>(
    context: context,
    title: context.l10n.captureCategorySheetTitle,
    returnFocusTo: returnFocusTo,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _PickerRow(
          key: const ValueKey<String>('capture-category-none'),
          icon: Icons.label_off_outlined,
          iconColor: context.saldovoColors.muted,
          title: context.l10n.captureWithoutCategory,
          subtitle: context.l10n.captureWithoutCategorySubtitle,
          selected: selectedId == null,
          semanticsLabel:
              '${context.l10n.captureWithoutCategory}, '
              '${context.l10n.captureWithoutCategorySubtitle}',
          onTap: () => Navigator.of(context).pop(const CategorySelection(null)),
        ),
        for (final Category category in sorted)
          _PickerRow(
            key: ValueKey<String>('capture-category-${category.id}'),
            icon: categoryIconData(category.icon),
            iconColor: categoryColorValue(category.color),
            title: category.name,
            subtitle: context.l10n.captureCategorySubtitle,
            archived: category.archivedAt != null,
            selected: selectedId == category.id,
            semanticsLabel: <String>[
              category.name,
              if (category.archivedAt != null)
                context.l10n.accountsArchivedBadge,
              context.l10n.captureCategorySubtitle,
            ].join(', '),
            onTap: () =>
                Navigator.of(context).pop(CategorySelection(category.id)),
          ),
      ],
    ),
  );
}

Future<AccountSheetResult?> showCaptureAccountSheet({
  required BuildContext context,
  required String title,
  required List<Account> accounts,
  required Map<String, int> balances,
  required String? selectedId,
  required bool target,
  String? sourceAccountId,
  bool allowCreateAccount = true,
  FocusNode? returnFocusTo,
}) {
  final AppLocalizations l10n = context.l10n;
  final List<Account> available = accounts
      .where((Account account) => !target || account.id != sourceAccountId)
      .toList(growable: false);
  return showAppSheet<AccountSheetResult>(
    context: context,
    title: title,
    returnFocusTo: returnFocusTo,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (available.isEmpty && target) ...<Widget>[
          EmptyState.compact(
            icon: Icons.account_balance_outlined,
            title: l10n.captureTargetSheetTitle,
            description: l10n.captureOnlyOneAccountHint,
          ),
          if (allowCreateAccount) ...<Widget>[
            const SizedBox(height: SaldovoSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const ValueKey<String>('capture-create-another-account'),
                onPressed: () =>
                    Navigator.of(context)
                        .pop(const AccountSheetResult.createNew()),
                child: Text(l10n.captureCreateAnotherAccount),
              ),
            ),
          ],
        ],
        for (final Account account in available)
          _PickerRow(
            key: ValueKey<String>('capture-account-${account.id}'),
            icon: account.icon.iconData,
            iconColor: context.saldovoColors.primary,
            title: account.name,
            subtitle:
                '${account.type.label(l10n)} · '
                '${AppFormats.currencyCents(balances[account.id] ?? 0)}',
            archived: account.archivedAt != null,
            selected: selectedId == account.id,
            semanticsLabel: <String>[
              account.name,
              account.type.label(l10n),
              if (account.archivedAt != null) l10n.accountsArchivedBadge,
              AppFormats.semanticCurrencyCents(balances[account.id] ?? 0),
            ].join(', '),
            onTap: () =>
                Navigator.of(context)
                    .pop(AccountSheetResult.picked(account.id)),
          ),
      ],
    ),
  );
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.semanticsLabel,
    required this.onTap,
    this.archived = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool archived;
  final bool selected;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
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
            Container(
              width: SaldovoSizes.settingsIconContainer,
              height: SaldovoSizes.settingsIconContainer,
              decoration: BoxDecoration(
                color: colors.surface2,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppIcon(
                icon,
                size: SaldovoSizes.iconSmall,
                color: iconColor,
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

Future<String?> showCaptureDateSheet({
  required BuildContext context,
  required String selectedDate,
  required DateTime now,
  FocusNode? returnFocusTo,
}) {
  return showAppSheet<String>(
    context: context,
    title: context.l10n.captureDateSheetTitle,
    returnFocusTo: returnFocusTo,
    child: _CaptureDateSheet(selectedDate: selectedDate, now: now),
  );
}

class _CaptureDateSheet extends StatefulWidget {
  const _CaptureDateSheet({required this.selectedDate, required this.now});

  final String selectedDate;
  final DateTime now;

  @override
  State<_CaptureDateSheet> createState() => _CaptureDateSheetState();
}

class _CaptureDateSheetState extends State<_CaptureDateSheet> {
  late int _year;
  late int _month;

  DateTime get _today =>
      DateTime(widget.now.year, widget.now.month, widget.now.day);

  String get _todayString => WallClock.formatDate(_today);

  String get _yesterdayString =>
      WallClock.formatDate(_today.subtract(const Duration(days: 1)));

  @override
  void initState() {
    super.initState();
    final DateTime? selected = DateTime.tryParse(widget.selectedDate);
    final DateTime initial = selected == null || selected.isAfter(_today)
        ? _today
        : selected;
    _year = initial.year;
    _month = initial.month;
  }

  bool get _atCurrentMonth {
    final DateTime today = _today;
    return _year == today.year && _month == today.month;
  }

  bool get _beforeFirstAllowed {
    return _year < 1900;
  }

  void _changeMonth(int delta) {
    setState(() {
      int nextMonth = _month + delta;
      int nextYear = _year;
      if (nextMonth < 1) {
        nextMonth = 12;
        nextYear -= 1;
      } else if (nextMonth > 12) {
        nextMonth = 1;
        nextYear += 1;
      }
      final DateTime today = _today;
      final bool afterCurrent =
          nextYear > today.year ||
          (nextYear == today.year && nextMonth > today.month);
      if (afterCurrent || nextYear < 1900) {
        return;
      }
      _year = nextYear;
      _month = nextMonth;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final List<String> weekdays = <String>[
      l10n.weekdayMondayShort,
      l10n.weekdayTuesdayShort,
      l10n.weekdayWednesdayShort,
      l10n.weekdayThursdayShort,
      l10n.weekdayFridayShort,
      l10n.weekdaySaturdayShort,
      l10n.weekdaySundayShort,
    ];
    final int daysInMonth = DateTime(_year, _month + 1, 0).day;
    final int leading = DateTime(_year, _month, 1).weekday - 1;
    final List<String?> cells = <String?>[
      for (int i = 0; i < leading; i++) null,
      for (int day = 1; day <= daysInMonth; day++)
        WallClock.formatDate(DateTime(_year, _month, day)),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    Widget quickDate(String label, String iso, Key key) {
      final bool selected = widget.selectedDate == iso;
      return AppTappable(
        key: key,
        semanticsLabel: label,
        selected: selected,
        excludeSemantics: true,
        borderRadius: BorderRadius.circular(SaldovoRadii.pill),
        onTap: () => Navigator.of(context).pop(iso),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: SaldovoSizes.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.md),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.surface,
            borderRadius: BorderRadius.circular(SaldovoRadii.pill),
            border: Border.all(color: selected ? colors.primary : colors.line),
          ),
          child: Text(
            label,
            style: SaldovoTypography.button.copyWith(
              color: selected ? colors.onPrimary : colors.ink,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          spacing: SaldovoSpacing.xs,
          runSpacing: SaldovoSpacing.xs,
          children: <Widget>[
            quickDate(
              l10n.captureDateToday,
              _todayString,
              const ValueKey<String>('capture-date-today'),
            ),
            quickDate(
              l10n.captureDateYesterday,
              _yesterdayString,
              const ValueKey<String>('capture-date-yesterday'),
            ),
          ],
        ),
        const SizedBox(height: SaldovoSpacing.md),
        Row(
          children: <Widget>[
            IconButton(
              key: const ValueKey<String>('capture-date-prev-month'),
              tooltip: l10n.capturePreviousMonth,
              onPressed: _beforeFirstAllowed ? null : () => _changeMonth(-1),
              icon: AppIcon(
                Icons.chevron_left,
                color: _beforeFirstAllowed ? colors.faint : colors.ink,
              ),
            ),
            Expanded(
              child: Text(
                AppFormats.monthYear(DateTime(_year, _month)),
                textAlign: TextAlign.center,
                style: SaldovoTypography.title.copyWith(color: colors.ink),
              ),
            ),
            IconButton(
              key: const ValueKey<String>('capture-date-next-month'),
              tooltip: l10n.captureNextMonth,
              onPressed: _atCurrentMonth ? null : () => _changeMonth(1),
              icon: AppIcon(
                Icons.chevron_right,
                color: _atCurrentMonth ? colors.faint : colors.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        Row(
          children: <Widget>[
            for (final String weekday in weekdays)
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    weekday,
                    textAlign: TextAlign.center,
                    style: SaldovoTypography.label.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: SaldovoSpacing.xxs),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            const double minWidth = SaldovoSizes.minTouchTarget * 7;
            final double gridWidth = constraints.maxWidth < minWidth
                ? minWidth
                : constraints.maxWidth;
            final Widget grid = SizedBox(
              width: gridWidth,
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cells.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisExtent: SaldovoSizes.minTouchTarget,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final String? iso = cells[index];
                  if (iso == null) {
                    return const SizedBox.shrink();
                  }
                  final int day = int.parse(iso.substring(8, 10));
                  final bool future = iso.compareTo(_todayString) > 0;
                  final bool selected = iso == widget.selectedDate;
                  final bool today = iso == _todayString;
                  final Color foreground = selected
                      ? colors.onPrimary
                      : (future ? colors.muted : colors.ink);
                  return AppTappable(
                    key: ValueKey<String>('capture-date-$iso'),
                    semanticsLabel: AppFormats.date(DateTime.parse(iso)),
                    selected: selected,
                    excludeSemantics: true,
                    borderRadius: BorderRadius.circular(SaldovoRadii.pill),
                    onTap: future ? null : () => Navigator.of(context).pop(iso),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? colors.primary : Colors.transparent,
                        shape: BoxShape.circle,
                        border: today && !selected
                            ? Border.all(color: colors.primary)
                            : null,
                      ),
                      child: Text(
                        '$day',
                        style: SaldovoTypography.body.copyWith(
                          color: foreground,
                          fontWeight: selected || today
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
            if (gridWidth <= constraints.maxWidth) {
              return grid;
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: grid,
            );
          },
        ),
      ],
    );
  }
}

Future<bool?> showCaptureDuplicateSheet({
  required BuildContext context,
  required String title,
  required int amountCents,
  required String typeLabel,
  required String dateLabel,
}) {
  final AppLocalizations l10n = context.l10n;
  final SaldovoColors colors = context.saldovoColors;
  return showAppSheet<bool>(
    context: context,
    title: l10n.captureDuplicateTitle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface2,
            borderRadius: BorderRadius.circular(SaldovoRadii.field),
          ),
          child: Padding(
            padding: const EdgeInsets.all(SaldovoSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '$title · ${AppFormats.currencyCents(amountCents)}',
                  style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
                ),
                const SizedBox(height: SaldovoSpacing.xxs),
                Text(
                  '$typeLabel · $dateLabel',
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: SaldovoSpacing.md),
        Text(
          l10n.captureDuplicateDescription,
          style: SaldovoTypography.body.copyWith(color: colors.ink),
        ),
        const SizedBox(height: SaldovoSpacing.lg),
        FilledButton(
          key: const ValueKey<String>('capture-duplicate-save'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.captureSaveAnyway),
        ),
        const SizedBox(height: SaldovoSpacing.xs),
        TextButton(
          key: const ValueKey<String>('capture-duplicate-back'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.captureBackToBooking),
        ),
      ],
    ),
  );
}
