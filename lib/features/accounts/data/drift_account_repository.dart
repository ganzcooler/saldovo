import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/ledger_sql.dart';
import '../../../core/domain/name_key.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/time/wall_clock.dart';
import '../../recurring/domain/recurring_status.dart';
import '../../transactions/data/drift_transaction_repository.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/account.dart';
import '../domain/account_opening.dart';
import '../domain/account_reconciliation.dart';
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
      final AccountRow? existing = await (_db.select(
        _db.accounts,
      )..where((Accounts tbl) => tbl.id.equals(account.id))).getSingleOrNull();
      if (existing != null && existing.type != account.type.name) {
        throw const ValidationFailure(field: 'type');
      }
      final Account normalized = normalizeAndValidateAccount(account);
      await (_db.update(
        _db.accounts,
      )..where((Accounts tbl) => tbl.id.equals(normalized.id))).write(
        normalized.toCompanion(nameKey: normalizeNameKey(normalized.name)),
      );
    });
  }

  @override
  Future<Account> updateDetails({
    required String id,
    required String name,
    required AccountIcon icon,
    String? iban,
  }) {
    return guardStorage(
      () => _db.transaction(() async {
        final AccountRow? existing = await (_db.select(
          _db.accounts,
        )..where((Accounts tbl) => tbl.id.equals(id))).getSingleOrNull();
        if (existing == null) {
          throw const NotFoundFailure(resource: 'account');
        }
        final Account normalized = normalizeAndValidateAccount(
          existing.toDomain().copyWith(name: name, icon: icon, iban: iban),
        );
        final String nameKey = normalizeNameKey(normalized.name);
        final AccountRow? nameConflict =
            await (_db.select(_db.accounts)
                  ..where((Accounts tbl) => tbl.nameKey.equals(nameKey))
                  ..limit(1))
                .getSingleOrNull();
        if (nameConflict != null && nameConflict.id != id) {
          throw const ValidationFailure(field: 'nameDuplicate');
        }
        final String? normalizedIban = normalized.iban;
        if (normalizedIban != null) {
          final AccountRow? ibanConflict =
              await (_db.select(_db.accounts)
                    ..where((Accounts tbl) => tbl.iban.equals(normalizedIban))
                    ..limit(1))
                  .getSingleOrNull();
          if (ibanConflict != null && ibanConflict.id != id) {
            throw const ValidationFailure(field: 'ibanDuplicate');
          }
        }
        await (_db.update(
          _db.accounts,
        )..where((Accounts tbl) => tbl.id.equals(id))).write(
          AccountsCompanion(
            name: Value(normalized.name),
            nameKey: Value(nameKey),
            icon: Value(normalized.icon.name),
            iban: Value(normalizedIban),
          ),
        );
        return normalized;
      }),
    );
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
  Future<void> archive({required String id, required DateTime archivedAt}) {
    return guardStorage(
      () => _db.transaction(() async {
        final AccountRow? existing = await (_db.select(
          _db.accounts,
        )..where((Accounts tbl) => tbl.id.equals(id))).getSingleOrNull();
        if (existing == null) {
          throw const NotFoundFailure(resource: 'account');
        }
        if (existing.archivedAt == null) {
          await (_db.update(
            _db.accounts,
          )..where((Accounts tbl) => tbl.id.equals(id))).write(
            AccountsCompanion(
              archivedAt: Value(WallClock.formatUtc(archivedAt)),
            ),
          );
        }
        final List<RecurringRuleRow> activeRules = await (_db.select(
          _db.recurringRules,
        )..where((RecurringRules tbl) => tbl.deletedAt.isNull())).get();
        final List<String> affectedRuleIds = activeRules
            .where(
              (RecurringRuleRow rule) =>
                  (rule.accountId == id || rule.targetAccountId == id) &&
                  isRecurringRuleActive(
                    nextDueDate: rule.nextDueDate,
                    endDate: rule.endDate,
                    paused: rule.paused,
                  ),
            )
            .map((RecurringRuleRow rule) => rule.id)
            .toList(growable: false);
        if (affectedRuleIds.isNotEmpty) {
          await (_db.update(_db.recurringRules)
                ..where((RecurringRules tbl) => tbl.id.isIn(affectedRuleIds)))
              .write(const RecurringRulesCompanion(paused: Value(true)));
        }
      }),
    );
  }

  @override
  Future<void> restore({required String id}) {
    return guardStorage(() async {
      final AccountRow? existing = await (_db.select(
        _db.accounts,
      )..where((Accounts tbl) => tbl.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        throw const NotFoundFailure(resource: 'account');
      }
      if (existing.archivedAt == null) {
        return;
      }
      await (_db.update(_db.accounts)
            ..where((Accounts tbl) => tbl.id.equals(id)))
          .write(const AccountsCompanion(archivedAt: Value<String?>(null)));
    });
  }

  @override
  Future<void> reorderActive({
    required AccountType type,
    required List<String> orderedIds,
  }) {
    return guardStorage(
      () => _db.transaction(() async {
        final List<AccountRow> rows =
            await (_db.select(_db.accounts)
                  ..where((Accounts tbl) => tbl.type.equals(type.name))
                  ..orderBy(<OrderClauseGenerator<$AccountsTable>>[
                    (Accounts tbl) => OrderingTerm.asc(tbl.sortOrder),
                    (Accounts tbl) => OrderingTerm.asc(tbl.nameKey),
                    (Accounts tbl) => OrderingTerm.asc(tbl.id),
                  ]))
                .get();
        final List<AccountRow> active = rows
            .where((AccountRow row) => row.archivedAt == null)
            .toList(growable: false);
        final Set<String> activeIds = active
            .map((AccountRow row) => row.id)
            .toSet();
        if (orderedIds.length != active.length ||
            orderedIds.toSet().length != orderedIds.length ||
            !activeIds.containsAll(orderedIds)) {
          throw const ValidationFailure(field: 'order');
        }
        final Map<String, AccountRow> activeById = <String, AccountRow>{
          for (final AccountRow row in active) row.id: row,
        };
        final List<AccountRow> reconstructed = <AccountRow>[];
        int nextActive = 0;
        for (final AccountRow row in rows) {
          if (row.archivedAt == null) {
            reconstructed.add(activeById[orderedIds[nextActive]]!);
            nextActive++;
          } else {
            reconstructed.add(row);
          }
        }
        for (int index = 0; index < reconstructed.length; index++) {
          final AccountRow row = reconstructed[index];
          if (row.sortOrder != index) {
            await (_db.update(_db.accounts)
                  ..where((Accounts tbl) => tbl.id.equals(row.id)))
                .write(AccountsCompanion(sortOrder: Value(index)));
          }
        }
      }),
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

  Future<int> _balanceAsOf(String accountId, String cutoff) async {
    final QueryRow row = await _db
        .customSelect(
          'SELECT '
          '  COALESCE((SELECT SUM(${sourceAccountDeltaExpression('')}) '
          '    FROM transactions WHERE deleted_at IS NULL '
          '      AND account_id = ? AND occurred_at <= ?), 0) + '
          '  COALESCE((SELECT SUM(amount_cents) FROM transactions '
          '    WHERE deleted_at IS NULL AND type = \'transfer\' '
          '      AND target_account_id = ? AND occurred_at <= ?), 0) '
          '  AS balance_cents',
          variables: <Variable<Object>>[
            Variable<String>(accountId),
            Variable<String>(cutoff),
            Variable<String>(accountId),
            Variable<String>(cutoff),
          ],
        )
        .getSingle();
    return row.read<int>('balance_cents');
  }

  @override
  Future<int> balanceAtEndOfDay({
    required String accountId,
    required String date,
    required DateTime now,
  }) {
    return guardStorage(() async {
      final String cutoff = reconciliationCutoff(date: date, now: now);
      final AccountRow? account = await (_db.select(
        _db.accounts,
      )..where((Accounts tbl) => tbl.id.equals(accountId))).getSingleOrNull();
      if (account == null) {
        throw const NotFoundFailure(resource: 'account');
      }
      return _balanceAsOf(accountId, cutoff);
    });
  }

  @override
  Future<ReconciliationOutcome> reconcile({
    required String accountId,
    required int actualBalanceCents,
    required String date,
    required DateTime now,
  }) {
    return guardStorage(
      () => _db.transaction(() async {
        final String cutoff = reconciliationCutoff(date: date, now: now);
        final AccountRow? account = await (_db.select(
          _db.accounts,
        )..where((Accounts tbl) => tbl.id.equals(accountId))).getSingleOrNull();
        if (account == null) {
          throw const NotFoundFailure(resource: 'account');
        }
        if (account.archivedAt != null) {
          throw const ValidationFailure(field: 'accountArchived');
        }
        final int calculated = await _balanceAsOf(accountId, cutoff);
        final Transaction? adjustment = buildReconciliationAdjustment(
          id: generateUuidV7(),
          accountId: accountId,
          actualBalanceCents: actualBalanceCents,
          calculatedBalanceCents: calculated,
          date: date,
          now: now,
        );
        if (adjustment != null) {
          await _transactions.insert(adjustment, now: now);
        }
        return ReconciliationOutcome(
          calculatedBalanceCents: calculated,
          differenceCents: actualBalanceCents - calculated,
          adjustment: adjustment,
        );
      }),
    );
  }
}
