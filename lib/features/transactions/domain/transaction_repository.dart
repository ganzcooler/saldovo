import 'capture_suggestions.dart';
import 'transaction.dart';

final class TransactionCursor {
  const TransactionCursor({required this.occurredAt, required this.id});

  final String occurredAt;
  final String id;
}

final class TransactionListFilter {
  const TransactionListFilter({
    this.accountId,
    this.categoryId,
    this.uncategorized = false,
    this.type,
  });

  final String? accountId;
  final String? categoryId;
  final bool uncategorized;
  final TransactionType? type;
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
