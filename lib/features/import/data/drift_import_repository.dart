import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/time/wall_clock.dart';
import '../../transactions/domain/transaction.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/import_models.dart';
import '../domain/import_repository.dart';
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
  Future<ImportBatch?> getBatch(String id) {
    return guardStorage(() async {
      final ImportBatchRow? row = await (_db.select(
        _db.importBatches,
      )..where((ImportBatches b) => b.id.equals(id))).getSingleOrNull();
      return row?.toDomain();
    });
  }

  @override
  Future<void> commitBatch({
    required ImportBatch batch,
    required List<ImportProblem> problems,
    required List<Transaction> transactions,
  }) async {
    await guardStorage(() async {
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
      await _db.transaction(() async {
        await _db.into(_db.importBatches).insert(batch.toCompanion());
        for (final ImportProblem problem in problems) {
          await _db.into(_db.importProblems).insert(problem.toCompanion());
        }
        await _transactions.insertAll(transactions);
      });
    });
    try {
      await _db.optimize();
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'import.optimize_failed',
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
