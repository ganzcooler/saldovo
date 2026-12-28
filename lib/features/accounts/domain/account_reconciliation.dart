/// Reconciliation math and adjustment creation.
library;

import '../../../core/errors/app_failure.dart';
import '../../../core/time/wall_clock.dart';
import '../../transactions/domain/adjustment_rules.dart';
import '../../transactions/domain/transaction.dart';

/// Result of a balance reconciliation.
final class ReconciliationOutcome {
  const ReconciliationOutcome({
    required this.calculatedBalanceCents,
    required this.differenceCents,
    this.adjustment,
  });

  /// Ledger balance at the chosen cutoff, computed by the repository.
  final int calculatedBalanceCents;

  /// `actual - calculated`; zero means no booking was created.
  final int differenceCents;

  /// The created adjustment when [differenceCents] is non-zero.
  final Transaction? adjustment;

  bool get hasDifference => differenceCents != 0;
}

/// Latest `occurred_at` cutoff included in a reconciliation for [date].
///
/// Today uses the current local minute (up to now); a past day includes all
/// bookings through `23:59`.
String reconciliationCutoff({required String date, required DateTime now}) {
  if (!WallClock.isValidDateNotFuture(date, now)) {
    throw const ValidationFailure(field: 'date');
  }
  final String today = WallClock.formatDate(now);
  if (date == today) {
    return WallClock.formatMinute(now);
  }
  return '${date}T23:59';
}

/// Computes the adjustment for a reconciliation, or null when actual equals
/// calculated (difference 0).
Transaction? buildReconciliationAdjustment({
  required String id,
  required String accountId,
  required int actualBalanceCents,
  required int calculatedBalanceCents,
  required String date,
  required DateTime now,
}) {
  final String occurredAt = reconciliationCutoff(date: date, now: now);
  final int difference = actualBalanceCents - calculatedBalanceCents;
  if (difference == 0) {
    return null;
  }
  return Transaction(
    id: id,
    type: TransactionType.adjustment,
    amountCents: difference,
    occurredAt: occurredAt,
    accountId: accountId,
    title: reconciliationTitle,
  );
}
