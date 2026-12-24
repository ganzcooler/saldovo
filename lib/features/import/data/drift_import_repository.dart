import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/time/wall_clock.dart';
import '../../transactions/data/transaction_mapper.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/import_models.dart';
import '../domain/import_repository.dart';
import 'import_mappers.dart';

class DriftImportRepository implements ImportRepository {
  DriftImportRepository(this._db);

  final AppDatabase _db;

  @override
  Future<bool> hasActiveDuplicate({
    required String accountId,
    required String importHash,
    required int occurrence,
  }) async {
    final TransactionRow? row =
        await (_db.select(_db.transactions)
              ..where(
                (Transactions t) =>
                    t.accountId.equals(accountId) &
                    t.importHash.equals(importHash) &
                    t.importOccurrence.equals(occurrence) &
                    t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  @override
  Future<ImportBatch?> getBatch(String id) async {
    final ImportBatchRow? row = await (_db.select(
      _db.importBatches,
    )..where((ImportBatches b) => b.id.equals(id))).getSingleOrNull();
    return row?.toDomain();
  }

  @override
  Future<void> commitBatch({
    required ImportBatch batch,
    required List<ImportProblem> problems,
    required List<Transaction> transactions,
  }) {
    return guardStorage(() async {
      await _db.transaction(() async {
        await _db.into(_db.importBatches).insert(batch.toCompanion());
        for (final ImportProblem problem in problems) {
          await _db.into(_db.importProblems).insert(problem.toCompanion());
        }
        for (final Transaction transaction in transactions) {
          await _db
              .into(_db.transactions)
              .insert(transaction.toInsertCompanion());
        }
      });
    });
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
        await (_db.update(_db.transactions)..where(
              (Transactions t) =>
                  t.importBatchId.equals(batchId) & t.deletedAt.isNull(),
            ))
            .write(TransactionsCompanion(deletedAt: Value(timestamp)));
        await (_db.update(
          _db.importBatches,
        )..where((ImportBatches b) => b.id.equals(batchId))).write(
          ImportBatchesCompanion(
            status: const Value('undone'),
            undoneAt: Value(timestamp),
          ),
        );
      });
    });
  }
}
