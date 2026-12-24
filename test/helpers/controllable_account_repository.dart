import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/domain/account_opening.dart';
import 'package:saldovo/features/accounts/domain/account_reconciliation.dart';
import 'package:saldovo/features/accounts/domain/account_repository.dart';

/// Test wrapper around an [AccountRepository] with switchable failures.
class ControllableAccountRepository implements AccountRepository {
  ControllableAccountRepository(this.delegate);

  final AccountRepository delegate;
  bool failGetAll = false;
  bool failUpdateDetails = false;
  bool failArchive = false;
  bool failRestore = false;
  bool failReorder = false;
  bool failBalanceAtEndOfDay = false;
  bool failReconcile = false;

  @override
  Future<List<Account>> getAll() {
    if (failGetAll) {
      return Future<List<Account>>.error(const StorageFailure());
    }
    return delegate.getAll();
  }

  @override
  Future<Account?> getById(String id) => delegate.getById(id);

  @override
  Future<void> insert(Account account) => delegate.insert(account);

  @override
  Future<void> update(Account account) => delegate.update(account);

  @override
  Future<Account> updateDetails({
    required String id,
    required String name,
    required AccountIcon icon,
    String? iban,
  }) {
    if (failUpdateDetails) {
      return Future<Account>.error(const StorageFailure());
    }
    return delegate.updateDetails(id: id, name: name, icon: icon, iban: iban);
  }

  @override
  Future<Account> createWithOpeningBalance(AccountOpening opening) =>
      delegate.createWithOpeningBalance(opening);

  @override
  Future<void> archive({required String id, required DateTime archivedAt}) {
    if (failArchive) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.archive(id: id, archivedAt: archivedAt);
  }

  @override
  Future<void> restore({required String id}) {
    if (failRestore) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.restore(id: id);
  }

  @override
  Future<void> reorderActive({
    required AccountType type,
    required List<String> orderedIds,
  }) {
    if (failReorder) {
      return Future<void>.error(const StorageFailure());
    }
    return delegate.reorderActive(type: type, orderedIds: orderedIds);
  }

  @override
  Future<Map<String, int>> currentBalances() => delegate.currentBalances();

  @override
  Future<int> balanceAtEndOfDay({
    required String accountId,
    required String date,
    required DateTime now,
  }) {
    if (failBalanceAtEndOfDay) {
      return Future<int>.error(const StorageFailure());
    }
    return delegate.balanceAtEndOfDay(
      accountId: accountId,
      date: date,
      now: now,
    );
  }

  @override
  Future<ReconciliationOutcome> reconcile({
    required String accountId,
    required int actualBalanceCents,
    required String date,
    required DateTime now,
  }) {
    if (failReconcile) {
      return Future<ReconciliationOutcome>.error(const StorageFailure());
    }
    return delegate.reconcile(
      accountId: accountId,
      actualBalanceCents: actualBalanceCents,
      date: date,
      now: now,
    );
  }
}
