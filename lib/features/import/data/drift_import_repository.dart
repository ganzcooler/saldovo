import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/time/wall_clock.dart';
import '../../accounts/domain/account_validation.dart';
import '../../transactions/data/mappers/transaction_mapper.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/import_hash.dart';
import '../domain/import_models.dart';
import '../domain/import_repository.dart';
import '../domain/text_normalization.dart';
import 'mappers/import_mappers.dart';

class DriftImportRepository implements ImportRepository {
  DriftImportRepository(this._db, this._transactions);

  final AppDatabase _db;
  final TransactionRepository _transactions;
  final AppLogger _logger = AppLogger('import');

  @override
  Future<bool> hasActiveDuplicate({
    required String accountId,
    required String importHash,
    required int occurrence,
  }) {
    return _transactions.hasActiveImportDuplicate(
      accountId: accountId,
      importHash: importHash,
      occurrence: occurrence,
    );
  }

  @override
  Future<List<ImportMappingTemplate>> getMappingTemplates() {
    return guardStorage(() async {
      final List<ImportMappingTemplateRow> rows =
          await (_db.select(_db.importMappingTemplates)
                ..orderBy(<OrderClauseGenerator<$ImportMappingTemplatesTable>>[
                  (ImportMappingTemplates tbl) =>
                      OrderingTerm.asc(tbl.headerSignature),
                ]))
              .get();
      return rows
          .map((ImportMappingTemplateRow row) => row.toDomain())
          .toList();
    });
  }

  @override
  Future<List<ImportBatch>> getBatches() {
    return guardStorage(() async {
      final List<ImportBatchRow> rows =
          await (_db.select(_db.importBatches)
                ..orderBy(<OrderClauseGenerator<$ImportBatchesTable>>[
                  (ImportBatches b) => OrderingTerm.desc(b.importedAt),
                  (ImportBatches b) => OrderingTerm.desc(b.id),
                ]))
              .get();
      return rows.map((ImportBatchRow row) => row.toDomain()).toList();
    });
  }

  @override
  Future<ImportBatch?> getBatch(String id) {
    return guardStorage(() async {
      final ImportBatchRow? row = await (_db.select(
        _db.importBatches,
      )..where((ImportBatches b) => b.id.equals(id))).getSingleOrNull();
      return row?.toDomain();
    });
  }

  @override
  Future<List<ImportProblem>> getProblems(String importBatchId) {
    return guardStorage(() async {
      final List<ImportProblemRow> rows =
          await (_db.select(_db.importProblems)
                ..where(
                  (ImportProblems p) => p.importBatchId.equals(importBatchId),
                )
                ..orderBy(<OrderClauseGenerator<$ImportProblemsTable>>[
                  (ImportProblems p) => OrderingTerm.asc(p.rowNumber),
                  (ImportProblems p) => OrderingTerm.asc(p.id),
                ]))
              .get();
      return rows.map((ImportProblemRow row) => row.toDomain()).toList();
    });
  }

  @override
  Future<ImportBatch?> findCommittedBatchByFileHash(String fileSha256) {
    return guardStorage(() async {
      final ImportBatchRow? row =
          await (_db.select(_db.importBatches)
                ..where(
                  (ImportBatches b) =>
                      b.fileSha256.equals(fileSha256) &
                      b.status.equals(ImportBatchStatus.committed.name),
                )
                ..orderBy(<OrderClauseGenerator<$ImportBatchesTable>>[
                  (ImportBatches b) => OrderingTerm.desc(b.importedAt),
                ])
                ..limit(1))
              .getSingleOrNull();
      return row?.toDomain();
    });
  }

  @override
  Future<int> activeTransactionCountForBatch(String importBatchId) {
    return guardStorage(() async {
      final QueryRow row = await _db
          .customSelect(
            'SELECT COUNT(*) AS n FROM transactions '
            'WHERE import_batch_id = ? AND deleted_at IS NULL',
            variables: <Variable<Object>>[Variable<String>(importBatchId)],
          )
          .getSingle();
      return row.read<int>('n');
    });
  }

  @override
  Future<Set<String>> activeImportSlots(String accountId) {
    return guardStorage(() async {
      final List<QueryRow> rows = await _db
          .customSelect(
            'SELECT import_hash, import_occurrence FROM transactions '
            'WHERE deleted_at IS NULL AND account_id = ? '
            'AND import_hash IS NOT NULL AND import_occurrence IS NOT NULL',
            variables: <Variable<Object>>[Variable<String>(accountId)],
          )
          .get();
      return <String>{
        for (final QueryRow row in rows)
          importSlotKey(
            row.read<String>('import_hash'),
            row.read<int>('import_occurrence'),
          ),
      };
    });
  }

  @override
  Future<Map<String, String?>> lastUsedCategoryIdsByKey() {
    return guardStorage(() async {
      final Set<String> activeCategoryIds =
          (await (_db.select(
                _db.categories,
              )..where((Categories c) => c.archivedAt.isNull())).get())
              .map((CategoryRow row) => row.id)
              .toSet();
      final List<QueryRow> rows = await _db
          .customSelect(
            'SELECT payee, title, category_id FROM transactions '
            "WHERE deleted_at IS NULL AND type IN ('expense','income') "
            'ORDER BY occurred_at DESC, id DESC',
          )
          .get();
      final Map<String, String?> result = <String, String?>{};
      for (final QueryRow row in rows) {
        final String? payee = row.readNullable<String>('payee');
        final String title = row.read<String>('title');
        final String key = normalizeLastUsedKey(
          payee != null && payee.trim().isNotEmpty ? payee : title,
        );
        if (key.isEmpty || result.containsKey(key)) {
          continue;
        }
        final String? categoryId = row.readNullable<String>('category_id');
        result[key] =
            categoryId != null && activeCategoryIds.contains(categoryId)
            ? categoryId
            : null;
      }
      return result;
    });
  }

  @override
  Future<void> commitBatch({
    required ImportBatch batch,
    required List<ImportProblem> problems,
    required List<Transaction> transactions,
    ImportMappingTemplate? mappingTemplate,
    String? accountIban,
    DateTime? now,
    void Function(int processed, int total)? onProgress,
  }) async {
    final DateTime effectiveNow = now ?? DateTime.now();
    try {
      await guardStorage(() async {
        final int total = transactions.length;
        await _db.transaction(() async {
          final AccountRow? account =
              await (_db.select(_db.accounts)
                    ..where((Accounts tbl) => tbl.id.equals(batch.accountId)))
                  .getSingleOrNull();
          if (account == null) {
            throw const ValidationFailure(field: 'account');
          }
          if (account.archivedAt != null) {
            throw const ValidationFailure(field: 'accountArchived');
          }
          _validateCommitTransactions(
            batch: batch,
            transactions: transactions,
            now: effectiveNow,
          );
          if (accountIban != null) {
            await _validateAndSaveAccountIban(
              account: account,
              rawIban: accountIban,
            );
          }
          await _insertBatchWithProblems(batch, problems);
          if (mappingTemplate != null) {
            await _upsertMappingTemplate(mappingTemplate);
          }
          const int chunkSize = 500;
          int processed = 0;
          onProgress?.call(0, total);
          for (int start = 0; start < total; start += chunkSize) {
            final int end = start + chunkSize < total
                ? start + chunkSize
                : total;
            await _db.batch((Batch dbBatch) {
              for (int i = start; i < end; i++) {
                dbBatch.insert(
                  _db.transactions,
                  transactions[i].toInsertCompanion(),
                );
              }
            });
            processed = end;
            onProgress?.call(processed, total);
            await Future<void>.value();
          }
        });
      });
    } on ValidationFailure {
      rethrow;
    } on NotFoundFailure {
      rethrow;
    } on Exception catch (error, stackTrace) {
      _logger.warning(
        'import.commit_failed',
        error: error,
        stackTrace: stackTrace,
      );
      await _recordFailedBatch(batch, problems);
      rethrow;
    }
    try {
      await _db.optimize();
    } on Exception catch (error, stackTrace) {
      _logger.warning(
        'import.optimize_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _validateAndSaveAccountIban({
    required AccountRow account,
    required String rawIban,
  }) async {
    final String? normalized = normalizeIban(rawIban);
    if (normalized == null || !isValidIban(normalized)) {
      throw const ValidationFailure(field: 'iban');
    }
    final String? existing = account.iban;
    if (existing != null && existing != normalized) {
      throw const ValidationFailure(field: 'ibanConflict');
    }
    if (existing == normalized) {
      return;
    }
    final AccountRow? conflict =
        await (_db.select(_db.accounts)
              ..where((Accounts tbl) => tbl.iban.equals(normalized))
              ..limit(1))
            .getSingleOrNull();
    if (conflict != null && conflict.id != account.id) {
      throw const ValidationFailure(field: 'ibanDuplicate');
    }
    await (_db.update(_db.accounts)
          ..where((Accounts tbl) => tbl.id.equals(account.id)))
        .write(AccountsCompanion(iban: Value(normalized)));
  }

  Future<void> _upsertMappingTemplate(ImportMappingTemplate template) async {
    final ImportMappingTemplateRow? existing =
        await (_db.select(_db.importMappingTemplates)
              ..where(
                (ImportMappingTemplates tbl) =>
                    tbl.headerSignature.equals(template.headerSignature),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) {
      await (_db.update(_db.importMappingTemplates)
            ..where((ImportMappingTemplates tbl) => tbl.id.equals(existing.id)))
          .write(
            ImportMappingTemplatesCompanion(
              mappingSnapshot: Value(template.mappingSnapshot),
              fallbackCategoryId: Value(template.fallbackCategoryId),
            ),
          );
      return;
    }
    await _db.into(_db.importMappingTemplates).insert(template.toCompanion());
  }

  void _validateCommitTransactions({
    required ImportBatch batch,
    required List<Transaction> transactions,
    required DateTime now,
  }) {
    final String latestMinute = WallClock.formatMinute(now);
    for (final Transaction transaction in transactions) {
      if (transaction.type != TransactionType.expense &&
          transaction.type != TransactionType.income) {
        throw const ValidationFailure(field: 'type');
      }
      if (transaction.accountId != batch.accountId) {
        throw const ValidationFailure(field: 'account');
      }
      if (transaction.importBatchId != batch.id) {
        throw const ValidationFailure(field: 'importBatch');
      }
      if (transaction.importHash == null ||
          transaction.importHash!.length != 64 ||
          transaction.importOccurrence == null ||
          transaction.importOccurrence! < 0) {
        throw const ValidationFailure(field: 'importIdentity');
      }
      if (!WallClock.isValidMinute(transaction.occurredAt) ||
          transaction.occurredAt.compareTo(latestMinute) > 0) {
        throw const ValidationFailure(field: 'occurredAt');
      }
      if (transaction.title.trim().isEmpty) {
        throw const ValidationFailure(field: 'title');
      }
    }
  }

  Future<void> _insertBatchWithProblems(
    ImportBatch batch,
    List<ImportProblem> problems,
  ) async {
    await _db.into(_db.importBatches).insert(batch.toCompanion());
    for (final ImportProblem problem in problems) {
      await _db.into(_db.importProblems).insert(problem.toCompanion());
    }
  }

  Future<void> _recordFailedBatch(
    ImportBatch batch,
    List<ImportProblem> problems,
  ) async {
    try {
      final ImportBatch failed = batch.copyWith(
        status: ImportBatchStatus.failed,
        rowsImported: 0,
        sumExpenseCents: 0,
        sumIncomeCents: 0,
        undoneAt: null,
      );
      await guardStorage(
        () => _db.transaction(() => _insertBatchWithProblems(failed, problems)),
      );
    } on Exception catch (error, stackTrace) {
      _logger.warning(
        'import.record_failed_batch_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> undoBatch(String batchId, DateTime undoneAt) {
    return guardStorage(() async {
      await _db.transaction(() async {
        final ImportBatchRow? row = await (_db.select(
          _db.importBatches,
        )..where((ImportBatches b) => b.id.equals(batchId))).getSingleOrNull();
        if (row == null) {
          throw const NotFoundFailure(resource: 'importBatch');
        }
        if (row.status == ImportBatchStatus.undone.name) {
          return;
        }
        if (row.status != ImportBatchStatus.committed.name) {
          throw const ValidationFailure(field: 'status');
        }
        final String timestamp = WallClock.formatUtc(undoneAt);
        await _transactions.softDeleteImportBatch(batchId, undoneAt);
        await (_db.update(
          _db.importBatches,
        )..where((ImportBatches b) => b.id.equals(batchId))).write(
          ImportBatchesCompanion(
            status: Value(ImportBatchStatus.undone.name),
            undoneAt: Value(timestamp),
          ),
        );
      });
    });
  }
}
