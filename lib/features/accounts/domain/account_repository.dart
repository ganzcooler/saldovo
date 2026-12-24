import 'account.dart';
import 'account_opening.dart';

abstract interface class AccountRepository {
  Future<List<Account>> getAll();

  Future<Account?> getById(String id);

  Future<void> insert(Account account);

  Future<void> update(Account account);

  /// Atomically creates an account and its optional opening balance booking.
  Future<Account> createWithOpeningBalance(AccountOpening opening);

  /// Current signed balances per account id, computed from the active ledger.
  ///
  /// Accounts without bookings are absent (treat as 0). Archived accounts are
  /// included: they continue to count toward net worth.
  Future<Map<String, int>> currentBalances();
}
