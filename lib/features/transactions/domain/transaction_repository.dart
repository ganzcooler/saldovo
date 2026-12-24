import 'capture_suggestions.dart';
import 'transaction.dart';
import 'transaction_filter.dart';
import 'transaction_statistics.dart';

export 'transaction_filter.dart';
export 'transaction_statistics.dart';

final class TransactionCursor {
  const TransactionCursor({required this.occurredAt, required this.id});

  final String occurredAt;
  final String id;
}

final class RunningBalance {
  const RunningBalance({
    required this.transactionId,
    required this.accountId,
    required this.balanceCents,
  });

  final String transactionId;
  final String accountId;
  final int balanceCents;
}

final class TransactionPage {
  const TransactionPage({
    required this.items,
    required this.hasMore,
    this.nextCursor,
  });

  final List<Transaction> items;
  final bool hasMore;
  final TransactionCursor? nextCursor;
}

abstract interface class TransactionRepository {
  Future<Transaction?> getById(String id);

  Future<void> insert(Transaction transaction, {DateTime? now});

  Future<void> insertAll(Iterable<Transaction> transactions, {DateTime? now});

  Future<void> update(Transaction transaction, {DateTime? now});

  /// Soft-deletes a normal booking. Adjustments are never soft-deleted.
  Future<void> softDelete(String id, DateTime deletedAt);

  /// Restores a soft-deleted booking (undo of a delete).
  Future<void> restore(String id);

  /// Soft-deletes all active bookings belonging to an import batch.
  Future<void> softDeleteImportBatch(String importBatchId, DateTime deletedAt);

  /// Whether an active booking already uses this CSV dedupe key.
  Future<bool> hasActiveImportDuplicate({
    required String accountId,
    required String importHash,
    required int occurrence,
  });

  /// Whether an occurrence exists, including soft-deleted tombstones.
  Future<bool> hasRecurringOccurrence({
    required String recurringRuleId,
    required String occurrenceDate,
  });

  /// Keyset-paginated list ordered by `occurred_at DESC, id DESC`.
  Future<TransactionPage> listPage({
    TransactionCursor? cursor,
    int limit = 50,
    TransactionListFilter? filter,
    String? search,
  });

  /// Running balances for all affected accounts of the page, computed in one
  /// bulk query over the complete non-deleted ledger.
  Future<List<RunningBalance>> runningBalancesForPage(
    List<String> transactionIds, {
    String? accountFilter,
  });

  /// Aggregate income, expenses, adjustments and count for the inclusive
  /// local date range (`fromDate`/`toDate` as `YYYY-MM-DD`).
  Future<TransactionPeriodTotals> periodTotals({
    required String fromDate,
    required String toDate,
  });

  /// Net category expenses (expenses minus income) for the inclusive local
  /// date range. Categories without expense/income bookings are absent;
  /// uncategorized, transfer and adjustment bookings are excluded.
  Future<Map<String, int>> categoryNetExpenses({
    required String fromDate,
    required String toDate,
  });

  /// Gross expense and income totals per category for [month] (`YYYY-MM`).
  ///
  /// Includes the `null` key for uncategorized bookings. Deleted bookings,
  /// transfers and balance adjustments are excluded.
  Future<Map<String?, CategoryMonthTotals>> categoryMonthTotals({
    required String month,
  });

  /// Combined period totals and per-category gross totals in one scan.
  Future<MonthlyActivityTotals> monthlyActivityTotals({required String month});

  /// Earliest month (`YYYY-MM`) with an active ledger entry of any type,
  /// including adjustments/opening balances; `null` when the ledger is empty.
  Future<String?> firstLedgerMonth();

  /// Net-worth closings and cashflows for every month in the inclusive range,
  /// computed in one range scan plus one prefix sum.
  Future<LedgerMonthSeries> ledgerMonthSeries({
    required String fromMonth,
    required String toMonth,
  });

  /// Cashflow (`income - expenses`) per month in the inclusive month range.
  /// Months without bookings are absent from the result.
  Future<Map<String, int>> monthlyCashflows({
    required String fromMonth,
    required String toMonth,
  });

  /// Net worth of all accounts for active bookings strictly before
  /// [occurredBefore] (`YYYY-MM-DDTHH:mm`).
  Future<int> netWorthBefore({required String occurredBefore});

  /// Net worth at the end of every month in the inclusive range
  /// [fromMonth]..[toMonth], using bookings strictly before the next month.
  Future<Map<String, int>> netWorthMonthEnds({
    required String fromMonth,
    required String toMonth,
  });

  /// Largest non-deleted expenses of [month], ordered by `amount_cents DESC`,
  /// `occurred_at DESC`, `id DESC`. Includes archived accounts/categories.
  Future<List<Transaction>> topExpensesForMonth({
    required String month,
    int limit = 5,
  });

  /// Active non-adjustment booking history aggregated per type and title for
  /// capture suggestions and last-used defaults.
  Future<List<CaptureHistoryEntry>> captureHistory();

  /// Whether an active booking matches the duplicate heuristic: same type,
  /// normalized title, amount and calendar day (account-independent).
  Future<bool> hasPotentialDuplicate({
    required TransactionType type,
    required String title,
    required int amountCents,
    required String occurredAt,
    String? excludeId,
  });
}
