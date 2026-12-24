import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/domain/name_key.dart';
import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_inline_error.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/section_heading.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_presentation.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_presentation.dart';
import '../domain/transaction.dart';
import '../domain/transaction_filter.dart';
import 'transaction_filter_presentation.dart';

/// Opens the "Buchungen filtern" sheet. Every valid selection is reported
/// immediately via [onChanged] while the sheet stays open.
Future<void> showTransactionFilterSheet({
  required BuildContext context,
  required TransactionListFilter filter,
  required List<Account> accounts,
  required List<Category> categories,
  required DateTime now,
  required ValueChanged<TransactionListFilter> onChanged,
  FocusNode? returnFocusTo,
}) {
  return showAppSheet<void>(
    context: context,
    title: context.l10n.transactionsFilterTitle,
    returnFocusTo: returnFocusTo,
    child: TransactionFilterSheet(
      initialFilter: filter,
      accounts: accounts,
      categories: categories,
      now: now,
      onChanged: onChanged,
    ),
  );
}

class TransactionFilterSheet extends StatefulWidget {
  const TransactionFilterSheet({
    super.key,
    required this.initialFilter,
    required this.accounts,
    required this.categories,
    required this.now,
    required this.onChanged,
  });

  final TransactionListFilter initialFilter;
  final List<Account> accounts;
  final List<Category> categories;
  final DateTime now;
  final ValueChanged<TransactionListFilter> onChanged;

  @override
  State<TransactionFilterSheet> createState() => _TransactionFilterSheetState();
}

class _TransactionFilterSheetState extends State<TransactionFilterSheet> {
  late TransactionListFilter _filter;
  late TransactionPeriodPreset _periodSelection;
  late DateTime _customFrom;
  late DateTime _customTo;
  TransactionPeriodError? _customError;

  DateTime get _today => WallClock.dateOnly(widget.now);

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    _periodSelection = widget.initialFilter.period.preset;
    final TransactionPeriod period = widget.initialFilter.period;
    if (period.preset == TransactionPeriodPreset.custom &&
        period.from != null &&
        period.to != null) {
      _customFrom = WallClock.dateOnly(period.from!);
      _customTo = WallClock.dateOnly(period.to!);
    } else {
      final DateTime today = _today;
      final TransactionDateBounds previousMonth =
          TransactionDateBounds.fullMonth(
            DateTime(today.year, today.month - 1, 1),
          );
      _customFrom = previousMonth.from;
      _customTo = previousMonth.to;
    }
  }

  void _apply(TransactionListFilter next) {
    setState(() => _filter = next);
    widget.onChanged(next);
  }

  void _selectPeriod(TransactionPeriod period) {
    if (period.preset == TransactionPeriodPreset.custom) {
      final TransactionPeriod custom = TransactionPeriod.custom(
        from: _customFrom,
        to: _customTo,
      );
      final TransactionPeriodError? error = validateTransactionCustomRange(
        from: _customFrom,
        to: _customTo,
        now: widget.now,
      );
      setState(() {
        _periodSelection = TransactionPeriodPreset.custom;
        _customError = error;
        if (error == null) {
          _filter = _filter.withPeriod(custom);
        }
      });
      if (error == null) {
        widget.onChanged(_filter);
      }
      return;
    }
    setState(() => _customError = null);
    _apply(_filter.withPeriod(period));
  }

  Future<void> _pickDate({required bool from}) async {
    final DateTime today = _today;
    final DateTime current = from ? _customFrom : _customTo;
    final DateTime initial = current.isAfter(today) ? today : current;
    final AppLocalizations l10n = context.l10n;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: from ? l10n.transactionsFilterFrom : l10n.transactionsFilterTo,
    );
    if (!mounted || picked == null) {
      return;
    }
    final DateTime date = WallClock.dateOnly(picked);
    setState(() {
      if (from) {
        _customFrom = date;
      } else {
        _customTo = date;
      }
    });
    final TransactionPeriodError? error = validateTransactionCustomRange(
      from: _customFrom,
      to: _customTo,
      now: widget.now,
    );
    setState(() {
      _customError = error;
      if (error == null) {
        _filter = _filter.withPeriod(
          TransactionPeriod.custom(from: _customFrom, to: _customTo),
        );
      }
    });
    if (error == null) {
      widget.onChanged(_filter);
    }
  }

  void _clearAll() {
    setState(() {
      _periodSelection = TransactionPeriodPreset.all;
      _customError = null;
    });
    _apply(_filter.clearFilters());
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<Account> accounts = List<Account>.of(widget.accounts)
      ..sort(
        (Account a, Account b) => _compareArchivedThenName(
          archivedA: a.archivedAt,
          nameA: a.name,
          archivedB: b.archivedAt,
          nameB: b.name,
        ),
      );
    final List<Category> categories = List<Category>.of(widget.categories)
      ..sort(
        (Category a, Category b) => _compareArchivedThenName(
          archivedA: a.archivedAt,
          nameA: a.name,
          archivedB: b.archivedAt,
          nameB: b.name,
        ),
      );
    final bool customSelected =
        _periodSelection == TransactionPeriodPreset.custom;
    final String? customErrorText = _customError == null
        ? null
        : transactionPeriodErrorText(_customError!, l10n);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SectionHeading(l10n.transactionsFilterPeriod),
        const SizedBox(height: SaldovoSpacing.xxs),
        _FilterOption(
          key: const ValueKey<String>('transactions-filter-period-all'),
          title: l10n.transactionsFilterPeriodAll,
          selected: _periodSelection == TransactionPeriodPreset.all,
          onTap: () => _selectPeriod(const TransactionPeriod.all()),
        ),
        _FilterOption(
          key: const ValueKey<String>('transactions-filter-period-this-month'),
          title: l10n.transactionsFilterPeriodThisMonth,
          selected: _periodSelection == TransactionPeriodPreset.thisMonth,
          onTap: () => _selectPeriod(const TransactionPeriod.thisMonth()),
        ),
        _FilterOption(
          key: const ValueKey<String>('transactions-filter-period-last-month'),
          title: l10n.transactionsFilterPeriodLastMonth,
          selected: _periodSelection == TransactionPeriodPreset.lastMonth,
          onTap: () => _selectPeriod(const TransactionPeriod.lastMonth()),
        ),
        _FilterOption(
          key: const ValueKey<String>('transactions-filter-period-custom'),
          title: l10n.transactionsFilterPeriodCustom,
          selected: customSelected,
          onTap: () => _selectPeriod(
            TransactionPeriod.custom(from: _customFrom, to: _customTo),
          ),
        ),
        if (customSelected) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _DateField(
                  key: const ValueKey<String>('transactions-filter-from'),
                  label: l10n.transactionsFilterFrom,
                  date: _customFrom,
                  error: customErrorText,
                  onTap: () => unawaited(_pickDate(from: true)),
                ),
              ),
              const SizedBox(width: SaldovoSpacing.xs),
              Expanded(
                child: _DateField(
                  key: const ValueKey<String>('transactions-filter-to'),
                  label: l10n.transactionsFilterTo,
                  date: _customTo,
                  error: customErrorText,
                  onTap: () => unawaited(_pickDate(from: false)),
                ),
              ),
            ],
          ),
          if (customErrorText != null) ...[
            const SizedBox(height: SaldovoSpacing.xs),
            AppInlineError(
              key: const ValueKey<String>('transactions-filter-period-error'),
              message: customErrorText,
            ),
          ],
        ],
        const SizedBox(height: SaldovoSpacing.md),
        SectionHeading(l10n.transactionsFilterAccount),
        const SizedBox(height: SaldovoSpacing.xxs),
        _FilterOption(
          key: const ValueKey<String>('transactions-filter-account-all'),
          title: l10n.transactionsFilterAccountAll,
          selected: _filter.accountId == null,
          onTap: () => _apply(_filter.withAccount(null)),
        ),
        for (final Account account in accounts)
          _FilterOption(
            key: ValueKey<String>('transactions-filter-account-${account.id}'),
            title: account.name,
            leading: _IconCircle(
              icon: account.icon.iconData,
              color: context.saldovoColors.primary,
            ),
            archived: account.archivedAt != null,
            selected: _filter.accountId == account.id,
            onTap: () => _apply(_filter.withAccount(account.id)),
          ),
        const SizedBox(height: SaldovoSpacing.md),
        SectionHeading(l10n.transactionsFilterCategory),
        const SizedBox(height: SaldovoSpacing.xxs),
        _FilterOption(
          key: const ValueKey<String>('transactions-filter-category-all'),
          title: l10n.transactionsFilterCategoryAll,
          selected: _filter.categoryId == null && !_filter.uncategorized,
          onTap: () => _apply(_filter.withCategory()),
        ),
        _FilterOption(
          key: const ValueKey<String>('transactions-filter-category-none'),
          title: l10n.captureWithoutCategory,
          leading: _IconCircle(
            icon: Icons.label_off_outlined,
            color: context.saldovoColors.muted,
          ),
          selected: _filter.uncategorized,
          onTap: () => _apply(_filter.withCategory(uncategorized: true)),
        ),
        for (final Category category in categories)
          _FilterOption(
            key: ValueKey<String>(
              'transactions-filter-category-${category.id}',
            ),
            title: category.name,
            leading: _ColorDot(color: categoryColorValue(category.color)),
            archived: category.archivedAt != null,
            selected: _filter.categoryId == category.id,
            onTap: () => _apply(_filter.withCategory(categoryId: category.id)),
          ),
        const SizedBox(height: SaldovoSpacing.md),
        SectionHeading(l10n.transactionsFilterType),
        const SizedBox(height: SaldovoSpacing.xxs),
        _FilterOption(
          key: const ValueKey<String>('transactions-filter-type-all'),
          title: l10n.transactionsFilterTypeAll,
          selected: _filter.type == null,
          onTap: () => _apply(_filter.withType(null)),
        ),
        for (final TransactionType type in TransactionType.values)
          _FilterOption(
            key: ValueKey<String>('transactions-filter-type-${type.name}'),
            title: transactionTypePluralLabel(type, l10n),
            selected: _filter.type == type,
            onTap: () => _apply(_filter.withType(type)),
          ),
        const SizedBox(height: SaldovoSpacing.lg),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: SaldovoSpacing.xs,
          runSpacing: SaldovoSpacing.xs,
          children: <Widget>[
            TextButton(
              key: const ValueKey<String>('transactions-filter-clear'),
              onPressed: _clearAll,
              child: Text(l10n.transactionsFilterClearAll),
            ),
            FilledButton(
              key: const ValueKey<String>('transactions-filter-done'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.transactionsFilterDone),
            ),
          ],
        ),
      ],
    );
  }
}

class _FilterOption extends StatelessWidget {
  const _FilterOption({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.leading,
    this.archived = false,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return AppTappable(
      semanticsLabel: archived
          ? '$title, ${l10n.accountsArchivedBadge}'
          : title,
      selected: selected,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.xs,
          vertical: SaldovoSpacing.xxs,
        ),
        child: Row(
          children: <Widget>[
            if (leading != null) ...<Widget>[
              leading!,
              const SizedBox(width: SaldovoSpacing.sm),
            ],
            Expanded(
              child: Wrap(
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
            ),
            if (selected)
              AppIcon(
                Icons.check,
                size: SaldovoSizes.iconSmall,
                color: colors.primary,
              ),
          ],
        ),
      ),
    );
  }
}

class _IconCircle extends StatelessWidget {
  const _IconCircle({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: SaldovoSizes.settingsIconContainer,
      height: SaldovoSizes.settingsIconContainer,
      decoration: BoxDecoration(
        color: context.saldovoColors.surface2,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: AppIcon(icon, size: SaldovoSizes.iconSmall, color: color),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: SaldovoSizes.settingsIconContainer,
      height: SaldovoSizes.settingsIconContainer,
      alignment: Alignment.center,
      child: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

int _compareArchivedThenName({
  required DateTime? archivedA,
  required String nameA,
  required DateTime? archivedB,
  required String nameB,
}) {
  final int archiveCompare = (archivedA == null ? 0 : 1).compareTo(
    archivedB == null ? 0 : 1,
  );
  if (archiveCompare != 0) {
    return archiveCompare;
  }
  return compareGermanNames(nameA, nameB);
}

class _DateField extends StatelessWidget {
  const _DateField({
    super.key,
    required this.label,
    required this.date,
    required this.onTap,
    this.error,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final String value = AppFormats.date(date);
    final List<String> semantics = <String>[label, value, ?error];
    return AppTappable(
      semanticsLabel: semantics.join(', '),
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.sm,
          vertical: SaldovoSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
          border: Border.all(color: colors.muted),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: SaldovoTypography.label.copyWith(color: colors.muted),
            ),
            const SizedBox(height: SaldovoSpacing.xxs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: SaldovoTypography.rowTitle.copyWith(
                  color: colors.ink,
                  fontFeatures: SaldovoTypography.tabularFigures,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
