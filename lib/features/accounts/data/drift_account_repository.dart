import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/name_key.dart';
import '../../../core/errors/storage_guard.dart';
import '../domain/account.dart';
import '../domain/account_repository.dart';
import '../domain/account_validation.dart';
import 'mappers/account_mapper.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Account>> getAll() {
    return guardStorage(() async {
      final List<AccountRow> rows =
          await (_db.select(_db.accounts)
                ..orderBy(<OrderClauseGenerator<$AccountsTable>>[
                  (Accounts tbl) => OrderingTerm.asc(tbl.type),
                  (Accounts tbl) => OrderingTerm.asc(tbl.sortOrder),
                  (Accounts tbl) => OrderingTerm.asc(tbl.nameKey),
                ]))
              .get();
      return rows.map((AccountRow row) => row.toDomain()).toList();
    });
  }

  @override
  Future<Account?> getById(String id) {
    return guardStorage(() async {
      final AccountRow? row = await (_db.select(
        _db.accounts,
      )..where((Accounts tbl) => tbl.id.equals(id))).getSingleOrNull();
      return row?.toDomain();
    });
  }

  @override
  Future<void> insert(Account account) {
    return guardStorage(() async {
      final Account normalized = normalizeAndValidateAccount(account);
      await _db
          .into(_db.accounts)
          .insert(
            normalized.toCompanion(nameKey: normalizeNameKey(normalized.name)),
          );
    });
  }

  @override
  Future<void> update(Account account) {
    return guardStorage(() async {
      final Account normalized = normalizeAndValidateAccount(account);
      await (_db.update(
        _db.accounts,
      )..where((Accounts tbl) => tbl.id.equals(normalized.id))).write(
        normalized.toCompanion(nameKey: normalizeNameKey(normalized.name)),
      );
    });
  }
}
