import 'account.dart';

abstract interface class AccountRepository {
  Future<List<Account>> getAll();

  Future<Account?> getById(String id);

  Future<void> insert(Account account);

  Future<void> update(Account account);
}
