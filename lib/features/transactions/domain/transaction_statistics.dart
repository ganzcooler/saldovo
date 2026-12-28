/// Gross expense and income totals of one category (or uncategorized) in a
/// calendar month.
final class CategoryMonthTotals {
  const CategoryMonthTotals({
    required this.expenseCents,
    required this.incomeCents,
  });

  final int expenseCents;
  final int incomeCents;

  /// Net expenses: expenses minus income. Negative values are income surplus.
  int get netExpenseCents => expenseCents - incomeCents;

  bool get hasActivity => expenseCents > 0 || incomeCents > 0;
}

/// Aggregate totals for a local calendar date range (`YYYY-MM-DD`, inclusive).
///
/// Only non-deleted bookings are included. Transfers are counted in [count]
/// but never in income, expenses, cashflow or net movement.
final class TransactionPeriodTotals {
  const TransactionPeriodTotals({
    required this.incomeCents,
    required this.expenseCents,
    required this.adjustmentCents,
    required this.count,
  });

  final int incomeCents;
  final int expenseCents;
  final int adjustmentCents;

  /// Number of non-deleted bookings of all types in the range.
  final int count;

  int get cashflowCents => incomeCents - expenseCents;

  /// Wealth Delta of all accounts in the range: cashflow plus signed balance
  /// corrections; transfers are net neutral.
  int get wealthDeltaCents => incomeCents - expenseCents + adjustmentCents;
}

/// Combined period totals and per-category gross totals of one month.
final class MonthlyActivityTotals {
  const MonthlyActivityTotals({required this.totals, required this.categories});

  final TransactionPeriodTotals totals;
  final Map<String?, CategoryMonthTotals> categories;
}

/// Monthly net-worth closing values and cashflows over a month range.
final class LedgerMonthSeries {
  const LedgerMonthSeries({
    required this.netWorthBeforeStartCents,
    required this.netWorthEnds,
    required this.cashflows,
  });

  /// Net worth strictly before the first month of the range.
  final int netWorthBeforeStartCents;

  /// Net worth at the end of each month in the range.
  final Map<String, int> netWorthEnds;

  /// Cashflow (`income - expenses`) for each month in the range; months
  /// without expense/income bookings are 0.
  final Map<String, int> cashflows;
}
