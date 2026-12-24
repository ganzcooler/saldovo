import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/ledger_sql.dart';
import '../../../core/domain/name_key.dart';
import '../../../core/errors/storage_guard.dart';
import '../../transactions/data/drift_transaction_repository.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/account.dart';
import '../domain/account_opening.dart';
import '../domain/account_repository.dart';
import '../domain/account_validation.dart';
import 'account_opening_writer.dart';
import 'mappers/account_mapper.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db, {TransactionRepository? transactions})
    : _transactions = transactions ?? DriftTransactionRepository(_db);

  final AppDatabase _db;
  final TransactionRepository _transactions;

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

  @override
  Future<Account> createWithOpeningBalance(AccountOpening opening) {
    return guardStorage(
      () => _db.transaction(
        () => writeNewAccount(
          db: _db,
          transactions: _transactions,
          opening: opening,
          now: DateTime.now(),
        ),
      ),
    );
  }

  @override
  Future<Map<String, int>> currentBalances() {
    return guardStorage(() async {
      final String delta = sourceAccountDeltaExpression(
        '',
      ); // source account contribution
      final List<QueryRow> rows = await _db
          .customSelect(
            'WITH deltas AS ('
            '  SELECT account_id AS account_id, '
            '    $delta AS delta_cents '
            '  FROM transactions WHERE deleted_at IS NULL '
            '  UNION ALL '
            '  SELECT target_account_id AS account_id, amount_cents AS delta_cents '
            '  FROM transactions WHERE deleted_at IS NULL '
            "    AND type = 'transfer' AND target_account_id IS NOT NULL"
            ') '
            'SELECT account_id, SUM(delta_cents) AS balance_cents '
            'FROM deltas GROUP BY account_id',
          )
          .get();
      return <String, int>{
        for (final QueryRow row in rows)
          row.read<String>('account_id'): row.read<int>('balance_cents'),
      };
    });
  }
}
