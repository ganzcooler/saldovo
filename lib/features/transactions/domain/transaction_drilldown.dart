import '../../../core/time/wall_clock.dart';
import 'transaction_filter.dart';

/// Category filter value representing the "Ohne Kategorie" drill-down.
const String uncategorizedDrilldownId = 'none';

/// Builds a typed transaction filter from drill-down route parameters.
///
/// Supports category + full month, "Ohne Kategorie" + full month (`categoryId`
/// is [uncategorizedDrilldownId]), and the unfiltered "Alle" target.
TransactionListFilter? transactionDrilldownFilter({
  String? categoryId,
  String? month,
}) {
  final bool uncategorized = categoryId == uncategorizedDrilldownId;
  final String? resolvedCategory =
      uncategorized || categoryId == null || categoryId.isEmpty
      ? null
      : categoryId;
  TransactionPeriod period = const TransactionPeriod.all();
  if (month != null && WallClock.isValidMonth(month)) {
    final DateTime? parsed = DateTime.tryParse('$month-01');
    if (parsed != null) {
      period = TransactionPeriod.fullMonth(parsed);
    }
  }
  final TransactionListFilter filter = TransactionListFilter(
    period: period,
    categoryId: resolvedCategory,
    uncategorized: uncategorized,
  );
  return filter.hasActiveFilters ? filter : null;
}
