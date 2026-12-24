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

  /// Total balance change of all accounts in the range (cashflow plus signed
  /// balance corrections; transfers are net neutral).
  int get netMovementCents => incomeCents - expenseCents + adjustmentCents;
}
