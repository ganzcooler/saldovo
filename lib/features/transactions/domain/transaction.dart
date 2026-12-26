import 'package:freezed_annotation/freezed_annotation.dart';

part 'transaction.freezed.dart';

enum TransactionType { expense, income, transfer, adjustment }

/// A ledger booking. [occurredAt] is local wall-clock `YYYY-MM-DDTHH:mm`.
@freezed
abstract class Transaction with _$Transaction {
  const factory Transaction({
    required String id,
    required TransactionType type,
    required int amountCents,
    required String occurredAt,
    required String accountId,
    String? targetAccountId,
    String? categoryId,
    required String title,
    String? payee,
    String? note,
    String? importBatchId,
    String? importHash,
    int? importOccurrence,
    String? recurringRuleId,
    String? occurrenceDate,
    DateTime? deletedAt,
  }) = _Transaction;
}
