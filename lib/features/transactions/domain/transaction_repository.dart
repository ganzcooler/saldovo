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

  Future<void> insert(Transaction transaction);

  Future<void> update(Transaction transaction);

  /// Soft-deletes a normal booking. Adjustments are never soft-deleted.
  Future<void> softDelete(String id, DateTime deletedAt);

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
}
