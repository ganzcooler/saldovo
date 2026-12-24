import 'recurring_rule.dart';

abstract interface class RecurringRepository {
  Future<RecurringRule?> getById(String id);

  Future<void> insert(RecurringRule rule);

  Future<void> update(RecurringRule rule);

  /// Creates all due occurrences up to [today] (`YYYY-MM-DD`) and advances
  /// each affected rule atomically. Returns the number of created bookings.
  Future<int> catchUpDue({required String today});
}
