import 'recurring_rule.dart';

/// Result of one catch-up pass.
///
/// Per-rule failures are isolated: other rules still run, but the failed
/// rules keep their pointers and are reported so the UI can offer a retry.
class RecurringCatchUpOutcome {
  const RecurringCatchUpOutcome({
    required this.createdCount,
    required this.failedRuleCount,
  });

  final int createdCount;
  final int failedRuleCount;

  bool get hasFailures => failedRuleCount > 0;
}

/// Optional richer reporting seam implemented by the Drift repository.
abstract interface class RecurringCatchUpReporter {
  Future<RecurringCatchUpOutcome> catchUpDueWithOutcome({
    required String today,
  });
}

abstract interface class RecurringRepository {
  /// All non-deleted rules, including paused and ended ones.
  Future<List<RecurringRule>> getAll();

  Future<RecurringRule?> getById(String id);

  /// Creates a rule and computes its initial `next_due_date` from the anchor.
  Future<void> insert(RecurringRule rule, {DateTime? now});

  /// Updates content and schedule of an existing rule.
  ///
  /// Content-only edits preserve `next_due_date`; schedule changes apply to
  /// future occurrences only. `start_date` and lifecycle state are immutable
  /// through this method.
  Future<void> update(RecurringRule rule, {DateTime? now});

  Future<void> pause({required String id});

  /// Resumes a paused rule, recalculating the next future candidate from
  /// [now] and `last_handled_date`, then the caller runs catch-up.
  Future<void> resume({required String id, required DateTime now});

  /// Skips the current `next_due_date` without creating a booking.
  Future<void> skipNextOccurrence({required String id});

  Future<void> softDelete({required String id, required DateTime deletedAt});

  /// Creates all due occurrences up to [today] (`YYYY-MM-DD`) and advances
  /// each affected rule atomically. Returns the number of created bookings.
  Future<int> catchUpDue({required String today});
}
