import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import '../domain/transaction.dart';
import '../domain/transaction_filter.dart';
import 'transaction_filter_presentation.dart';

/// Fixed header above the transaction list: search field, active filter chips
/// and the filter button with active dimension count.
class TransactionListHeader extends StatelessWidget {
  const TransactionListHeader({
    super.key,
    required this.searchController,
    required this.searchFocusNode,
    required this.searchText,
    required this.searchPending,
    required this.searchHint,
    required this.filter,
    required this.accountsById,
    required this.categoriesById,
    required this.now,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onSearchCleared,
    required this.onOpenFilters,
    required this.onFilterChanged,
  });

  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final String searchText;
  final bool searchPending;
  final String? searchHint;
  final TransactionListFilter filter;
  final Map<String, Account> accountsById;
  final Map<String, Category> categoriesById;
  final DateTime now;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onSearchCleared;
  final VoidCallback onOpenFilters;
  final ValueChanged<TransactionListFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final int activeCount = filter.activeDimensionCount;
    final List<_FilterChipData> chips = _chips(l10n);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bg,
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.xs,
              SaldovoSpacing.md,
              SaldovoSpacing.xs,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Focus(
                    onKeyEvent: (FocusNode node, KeyEvent event) {
                      if (event is KeyDownEvent &&
                          event.logicalKey == LogicalKeyboardKey.escape) {
                        onSearchCleared();
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: Semantics(
                      label: l10n.transactionsSearchLabel,
                      child: TextField(
                        key: const ValueKey<String>(
                          'transactions-search-field',
                        ),
                        controller: searchController,
                        focusNode: searchFocusNode,
                        textInputAction: TextInputAction.search,
                        onChanged: onSearchChanged,
                        onSubmitted: onSearchSubmitted,
                        decoration: InputDecoration(
                          hintText: l10n.transactionsSearchHint,
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(SaldovoSpacing.sm),
                            child: AppIcon(
                              Icons.search,
                              size: SaldovoSizes.iconSmall,
                              color: colors.muted,
                            ),
                          ),
                          suffixIcon: _buildSuffix(context),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: SaldovoSpacing.xs),
                _FilterButton(count: activeCount, onPressed: onOpenFilters),
              ],
            ),
          ),
          if (searchHint case final String hint)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SaldovoSpacing.md,
                0,
                SaldovoSpacing.md,
                SaldovoSpacing.xs,
              ),
              child: Text(
                hint,
                key: const ValueKey<String>('transactions-search-hint'),
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                ),
              ),
            ),
          if (chips.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SaldovoSpacing.md,
                0,
                SaldovoSpacing.md,
                SaldovoSpacing.xs,
              ),
              child: Wrap(
                spacing: SaldovoSpacing.xs,
                runSpacing: SaldovoSpacing.xxs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  for (final _FilterChipData chip in chips)
                    _FilterChip(
                      key: ValueKey<String>(
                        'transactions-filter-chip-${chip.dimension}',
                      ),
                      label: chip.label,
                      onRemove: chip.onRemove,
                    ),
                  TextButton(
                    key: const ValueKey<String>('transactions-clear-filters'),
                    onPressed: () => onFilterChanged(filter.clearFilters()),
                    child: Text(l10n.transactionsClearFilters),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget? _buildSuffix(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final bool showSpinner = searchPending && searchText.trim().isNotEmpty;
    final bool showClear = searchText.isNotEmpty;
    if (!showSpinner && !showClear) {
      return null;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (showSpinner)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.xs),
            child: Semantics(
              label: l10n.transactionsSearchLoading,
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    key: const ValueKey<String>('transactions-search-spinner'),
                    strokeWidth: 2,
                    color: colors.primary,
                  ),
                ),
              ),
            ),
          ),
        if (showClear)
          IconButton(
            key: const ValueKey<String>('transactions-search-clear'),
            tooltip: l10n.transactionsSearchClear,
            onPressed: onSearchCleared,
            icon: AppIcon(
              Icons.close,
              size: SaldovoSizes.iconSmall,
              color: colors.muted,
            ),
          ),
      ],
    );
  }

  List<_FilterChipData> _chips(AppLocalizations l10n) {
    final List<_FilterChipData> chips = <_FilterChipData>[];
    if (filter.period.isActive) {
      chips.add(
        _FilterChipData(
          dimension: 'period',
          label: transactionPeriodChipLabel(filter.period, now, l10n),
          onRemove: () =>
              onFilterChanged(filter.withPeriod(const TransactionPeriod.all())),
        ),
      );
    }
    if (filter.accountId case final String accountId) {
      chips.add(
        _FilterChipData(
          dimension: 'account',
          label: accountsById[accountId]?.name ?? accountId,
          onRemove: () => onFilterChanged(filter.withAccount(null)),
        ),
      );
    }
    if (filter.uncategorized) {
      chips.add(
        _FilterChipData(
          dimension: 'category',
          label: l10n.captureWithoutCategory,
          onRemove: () => onFilterChanged(filter.withCategory()),
        ),
      );
    } else if (filter.categoryId case final String categoryId) {
      chips.add(
        _FilterChipData(
          dimension: 'category',
          label: categoriesById[categoryId]?.name ?? categoryId,
          onRemove: () => onFilterChanged(filter.withCategory()),
        ),
      );
    }
    if (filter.type case final TransactionType type) {
      chips.add(
        _FilterChipData(
          dimension: 'type',
          label: transactionTypePluralLabel(type, l10n),
          onRemove: () => onFilterChanged(filter.withType(null)),
        ),
      );
    }
    return chips;
  }
}

class _FilterChipData {
  const _FilterChipData({
    required this.dimension,
    required this.label,
    required this.onRemove,
  });

  final String dimension;
  final String label;
  final VoidCallback onRemove;
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({super.key, required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return AppTappable(
      semanticsLabel: l10n.transactionsRemoveFilter(label),
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.pill),
      onTap: onRemove,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.sm),
        decoration: BoxDecoration(
          color: colors.surface2,
          borderRadius: BorderRadius.circular(SaldovoRadii.pill),
          border: Border.all(color: colors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: SaldovoSpacing.xxs),
            AppIcon(Icons.close, size: 14, color: colors.muted),
          ],
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String tooltip = count > 0
        ? l10n.transactionsFilterButtonActive(count)
        : l10n.transactionsFilterButton;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        IconButton(
          key: const ValueKey<String>('transactions-filter-button'),
          tooltip: tooltip,
          onPressed: onPressed,
          icon: AppIcon(
            Icons.filter_list,
            color: count > 0 ? colors.primary : colors.ink,
          ),
        ),
        if (count > 0)
          Positioned(
            right: 2,
            top: 2,
            child: IgnorePointer(
              child: Container(
                key: const ValueKey<String>('transactions-filter-count'),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(SaldovoRadii.pill),
                ),
                child: Text(
                  '$count',
                  style: SaldovoTypography.label.copyWith(
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
