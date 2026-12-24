import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/recurring/domain/recurring_repository.dart';
import 'package:saldovo/features/recurring/domain/recurring_rule.dart';

/// Test wrapper around a [RecurringRepository] with switchable failures.
class ControllableRecurringRepository implements RecurringRepository {
  ControllableRecurringRepository(this.delegate);

  final RecurringRepository delegate;
  bool failGetAll = false;
  bool failInsert = false;
  bool failUpdate = false;
  bool failPause = false;
  bool failResume = false;
  bool failSkip = false;
  bool failDelete = false;
  bool failCatchUp = false;

  @override
  Future<List<RecurringRule>> getAll() {
    if (failGetAll) {
      return Future<List<RecurringRule>>.error(const StorageFailure());
    }
    return delegate.getAll();
  }

  @override
  Future<RecurringRule?> getById(String id) => delegate.getById(id);

  @override
  Future<void> insert(RecurringRule rule, {DateTime? now}) {
    if (failInsert) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.insert(rule, now: now);
  }

  @override
  Future<void> update(RecurringRule rule, {DateTime? now}) {
    if (failUpdate) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.update(rule, now: now);
  }

  @override
  Future<void> pause({required String id}) {
    if (failPause) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.pause(id: id);
  }

  @override
  Future<void> resume({required String id, required DateTime now}) {
    if (failResume) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.resume(id: id, now: now);
  }

  @override
  Future<void> skipNextOccurrence({required String id}) {
    if (failSkip) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.skipNextOccurrence(id: id);
  }

  @override
  Future<void> softDelete({required String id, required DateTime deletedAt}) {
    if (failDelete) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.softDelete(id: id, deletedAt: deletedAt);
  }

  @override
  Future<int> catchUpDue({required String today}) {
    if (failCatchUp) {
      return Future<int>.error(const ValidationFailure());
    }
    return delegate.catchUpDue(today: today);
  }
}
