import 'account.dart';
import 'account_opening.dart';
import 'account_reconciliation.dart';

abstract interface class AccountRepository {
  Future<List<Account>> getAll();

  Future<Account?> getById(String id);

  Future<void> insert(Account account);

  Future<void> update(Account account);

  /// Updates editable details (name, icon, IBAN) while keeping type, order and
  /// archive state. Enforces uniqueness across all accounts incl. archived.
  Future<Account> updateDetails({
    required String id,
    required String name,
    required AccountIcon icon,
    String? iban,
  });

  /// Atomically creates an account and its optional opening balance booking.
  Future<Account> createWithOpeningBalance(AccountOpening opening);

  /// Archives an account without changing its ledger or sort position and
  /// pauses affected active recurring rules.
  Future<void> archive({required String id, required DateTime archivedAt});

  /// Restores an archived account at its preserved sort position.
  Future<void> restore({required String id});

  /// Reorders active accounts within one type group. Archived accounts keep
  /// their preserved positions for restoration.
  Future<void> reorderActive({
    required AccountType type,
    required List<String> orderedIds,
  });

  /// Current signed balances per account id, computed from the active ledger.
  ///
  /// Accounts without bookings are absent (treat as 0). Archived accounts are
  /// included: they continue to count toward net worth.
  Future<Map<String, int>> currentBalances();

  /// Signed ledger balance of one account up to the end of [date] (today up to
  /// [now]'s local minute, past days through `23:59`).
  Future<int> balanceAtEndOfDay({
    required String accountId,
    required String date,
    required DateTime now,
  });

  /// Atomically computes the balance at the chosen day and, when `actual`
  /// differs, appends a `Saldenabgleich` adjustment. Differences of zero never
  /// create a booking.
  Future<ReconciliationOutcome> reconcile({
    required String accountId,
    required int actualBalanceCents,
    required String date,
    required DateTime now,
  });
}
