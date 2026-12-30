import 'dart:io';

import 'package:drift/drift.dart' show Batch, QueryRow;
// ignore: experimental_member_use
import 'package:drift/remote.dart' show DriftRemoteException;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/backup_payload_schema.dart';
import '../domain/backup_restore_models.dart';
import '../domain/backup_restore_store.dart';
import '../domain/restore_journal.dart';
import 'restore_file_system.dart';

const int _sqliteConstraint = 19;
const int _sqliteFull = 13;
const int _sqliteIoErr = 10;

/// Imports a verified restore plan into a staging database next to the live
/// database, verifies it, then swaps it atomically with journal recovery.
class DriftBackupRestoreStore implements BackupRestoreStore {
  DriftBackupRestoreStore({
    required this.fileSystem,
    required this.readLiveDatabase,
    required this.onDatabaseReplaced,
    RestoreDatabaseOpener? openDatabase,
    RestoreDatabaseOpener? openStagingDatabase,
    DateTime Function()? clock,
  }) : openDatabase =
           openDatabase ?? ((File file) async => AppDatabase.open(file)),
       openStagingDatabase = openStagingDatabase ?? _defaultOpenStagingDatabase,
       clock = clock ?? DateTime.now;

  final RestoreFileSystem fileSystem;
  final Future<AppDatabase> Function() readLiveDatabase;
  final Future<void> Function(AppDatabase database) onDatabaseReplaced;
  final RestoreDatabaseOpener openDatabase;
  final RestoreDatabaseOpener openStagingDatabase;
  final DateTime Function() clock;
  final AppLogger _logger = AppLogger('backup');

  static Future<AppDatabase> _defaultOpenStagingDatabase(File file) async {
    return AppDatabase.openRestoreStaging(file);
  }

  @override
  Future<bool> hasExistingData() {
    return guardStorage(() async {
      final AppDatabase db = await readLiveDatabase();
      for (final String table in backupExistingDataProbeTables) {
        final row = await db
            .customSelect('SELECT EXISTS(SELECT 1 FROM $table) AS present')
            .getSingle();
        if (row.data.values.first == 1) {
          return true;
        }
      }
      return false;
    });
  }

  @override
  Future<int> estimatedDatabaseBytes() {
    return guardStorage(() async {
      final AppDatabase db = await readLiveDatabase();
      final pageCount = await db.customSelect('PRAGMA page_count').getSingle();
      final pageSize = await db.customSelect('PRAGMA page_size').getSingle();
      final Object? count = pageCount.data.values.firstOrNull;
      final Object? size = pageSize.data.values.firstOrNull;
      if (count is int && size is int) {
        return count * size;
      }
      return 0;
    });
  }

  @override
  Future<RestoreExecutionOutcome> restore(
    RestorePlan plan, {
    required BackupRestoreCancelToken cancelToken,
    required void Function(RestorePhase phase) onPhase,
  }) async {
    final RestorePaths paths = await fileSystem.paths();
    cancelToken.throwIfCancelled();
    onPhase(RestorePhase.staging);
    RestoreJournal journal = RestoreJournal(
      state: RestoreJournalState.prepared,
      livePath: paths.live,
      stagedPath: paths.staged,
      backupPath: paths.backup,
      startedAt: clock().toUtc(),
    );
    try {
      await fileSystem.writeJournal(paths.journal, journal);
    } on Exception catch (error) {
      _logger.warning('backup.restore_journal_write_failed', error: error);
      throw _mapRawStorageError(error);
    }

    AppDatabase? staging;
    AppDatabase? live;
    AppDatabase? replacement;
    bool liveClosed = false;
    bool swapStarted = false;
    bool committed = false;
    try {
      await fileSystem.deleteWithSidecars(paths.staged);
      await fileSystem.deleteWithSidecars(paths.backup);
      staging = await openStagingDatabase(File(paths.staged));
      await staging.ensureReady();
      await _importStaging(staging, plan, cancelToken);
      cancelToken.throwIfCancelled();
      await _verifyStaging(staging, plan);
      cancelToken.throwIfCancelled();
      await _installSearchSchema(staging);
      await staging.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
      await staging.close();
      staging = null;
      for (final String sidecar in RestorePaths.sidecars(paths.staged)) {
        await fileSystem.delete(sidecar);
      }

      cancelToken.throwIfCancelled();
      onPhase(RestorePhase.swapping);
      live = await readLiveDatabase();
      try {
        await live.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
      } on Exception {
        // Closing the connection still checkpoints; proceed carefully.
      }
      await live.close();
      liveClosed = true;
      for (final String sidecar in RestorePaths.sidecars(paths.live)) {
        await fileSystem.delete(sidecar);
      }

      journal = journal.withState(RestoreJournalState.swapping);
      await fileSystem.writeJournal(paths.journal, journal);
      swapStarted = true;

      await fileSystem.deleteWithSidecars(paths.backup);
      await fileSystem.rename(paths.live, paths.backup);
      await fileSystem.rename(paths.staged, paths.live);

      journal = journal.withState(RestoreJournalState.verifying);
      await fileSystem.writeJournal(paths.journal, journal);
      onPhase(RestorePhase.verifying);

      replacement = await openDatabase(File(paths.live));
      await replacement.ensureReady();
      await _verifyLiveDatabase(replacement, plan);
      committed = true;
      onPhase(RestorePhase.finishing);
      journal = journal.withState(RestoreJournalState.done);
      try {
        await fileSystem.writeJournal(paths.journal, journal);
      } on Exception catch (error) {
        _logger.warning(
          'backup.restore_journal_done_write_failed',
          error: error,
        );
      }
      await onDatabaseReplaced(replacement);
      try {
        await fileSystem.deleteWithSidecars(paths.backup);
        await fileSystem.deleteJournal(paths.journal);
      } on Exception catch (error) {
        // The restore itself succeeded; next startup removes the done journal
        // and the pre-restore copy.
        _logger.warning('backup.restore_cleanup_failed', error: error);
      }
      return RestoreExecutionOutcome(counts: Map<String, int>.of(plan.counts));
    } on BackupRestoreCancelled {
      await _cleanupOnCancellation(paths, staging, liveClosed: liveClosed);
      rethrow;
    } on Exception catch (error, stackTrace) {
      await _cleanupQuietly(staging);
      if (committed) {
        throw _mapRawStorageError(error);
      }
      final Object mappedError = _mapRawStorageError(error);
      if (swapStarted && liveClosed) {
        await _attemptRollback(
          paths,
          error,
          stackTrace,
          replacement: replacement,
        );
        Error.throwWithStackTrace(mappedError, stackTrace);
      }
      // Failure before swap: live database is untouched.
      if (!liveClosed) {
        await _cleanupAfterPreSwapFailure(paths);
        Error.throwWithStackTrace(mappedError, stackTrace);
      }
      // Live was closed but the swap never started: reopen the unchanged file.
      await _cleanupAfterPreSwapFailure(paths);
      try {
        final AppDatabase reopened = await openDatabase(File(paths.live));
        await onDatabaseReplaced(reopened);
      } on Exception catch (rollbackError, rollbackStack) {
        _logger.error(
          'backup.restore_rollback_failed',
          error: rollbackError,
          stackTrace: rollbackStack,
        );
        throw RestoreRollbackFailure(cause: rollbackError);
      }
      Error.throwWithStackTrace(mappedError, stackTrace);
    } finally {
      if (staging != null) {
        await _cleanupQuietly(staging);
      }
    }
  }

  Future<void> _cleanupOnCancellation(
    RestorePaths paths,
    AppDatabase? staging, {
    required bool liveClosed,
  }) async {
    await _cleanupQuietly(staging);
    if (!liveClosed) {
      await fileSystem.deleteWithSidecars(paths.staged);
      await fileSystem.deleteJournal(paths.journal);
    }
  }

  Future<void> _cleanupAfterPreSwapFailure(RestorePaths paths) async {
    try {
      await fileSystem.deleteWithSidecars(paths.staged);
      await fileSystem.deleteJournal(paths.journal);
    } on Exception {
      // Next startup journal recovery finishes cleanup.
    }
  }

  Future<void> _attemptRollback(
    RestorePaths paths,
    Object originalError,
    StackTrace stackTrace, {
    AppDatabase? replacement,
  }) async {
    _logger.warning(
      'backup.restore_failed',
      error: originalError,
      stackTrace: stackTrace,
    );
    try {
      if (replacement != null) {
        try {
          await replacement.close();
        } on Exception {
          // Continue rollback.
        }
      }
      final RestoreJournal? current = await fileSystem.readJournal(
        paths.journal,
      );
      if (current != null) {
        final bool backupExists = await fileSystem.exists(paths.backup);
        final bool liveExists = await fileSystem.exists(paths.live);
        if (backupExists) {
          // Restore the pre-restore database and clear the journal.
          await fileSystem.deleteWithSidecars(paths.live);
          await fileSystem.deleteWithSidecars(paths.staged);
          await fileSystem.rename(paths.backup, paths.live);
          await fileSystem.deleteJournal(paths.journal);
        } else if (liveExists) {
          // The swap failed before the original live file was moved aside.
          await fileSystem.deleteWithSidecars(paths.staged);
          await fileSystem.deleteJournal(paths.journal);
        } else {
          throw const RestoreRecoveryFailure();
        }
      }
      final AppDatabase reopened = await openDatabase(File(paths.live));
      await onDatabaseReplaced(reopened);
    } on Exception catch (rollbackError) {
      _logger.error(
        'backup.restore_rollback_failed',
        error: rollbackError,
        stackTrace: stackTrace,
      );
      throw RestoreRollbackFailure(cause: rollbackError);
    }
  }

  Future<void> _cleanupQuietly(AppDatabase? database) async {
    if (database == null) {
      return;
    }
    try {
      await database.close();
    } on Exception {
      // Best effort cleanup.
    }
  }

  Future<void> _importStaging(
    AppDatabase staging,
    RestorePlan plan,
    BackupRestoreCancelToken cancelToken,
  ) async {
    try {
      await staging.transaction(() async {
        for (final String key in backupRestoreImportOrder) {
          final BackupTableSpec spec = backupPayloadSpecsByKey[key]!;
          final String columns = spec.columnNames.join(', ');
          final String placeholders = List<String>.filled(
            spec.columns.length,
            '?',
          ).join(', ');
          final String sql =
              'INSERT INTO ${spec.tableName} ($columns) VALUES ($placeholders)';
          final List<Map<String, Object?>> rows = plan.tables[key]!;
          const int chunkSize = 500;
          for (int start = 0; start < rows.length; start += chunkSize) {
            cancelToken.throwIfCancelled();
            final int end = start + chunkSize < rows.length
                ? start + chunkSize
                : rows.length;
            await staging.batch((Batch batch) {
              for (int index = start; index < end; index++) {
                final Map<String, Object?> row = rows[index];
                batch.customStatement(sql, <Object?>[
                  for (final BackupColumnSpec column in spec.columns)
                    _sqliteValue(row[column.name]),
                ]);
              }
            });
          }
        }
      });
    } on BackupRestoreCancelled {
      rethrow;
    } on Exception catch (error) {
      final Object unwrapped = error is DriftRemoteException
          ? error.remoteCause
          : error;
      _logger.warning('backup.restore_import_failed', error: unwrapped);
      if (unwrapped is sqlite.SqliteException) {
        final int code = unwrapped.resultCode & 0xff;
        if (code == _sqliteFull || code == _sqliteIoErr) {
          throw const StorageFailure(kind: StorageFailureKind.full);
        }
        if (code == _sqliteConstraint) {
          throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
        }
      }
      throw const StorageFailure();
    }
  }

  Object _mapRawStorageError(Object error) {
    if (error is AppFailure ||
        error is BackupRestoreCancelled ||
        error is RestoreRollbackFailure ||
        error is RestoreRecoveryFailure) {
      return error;
    }
    final Object unwrapped = error is DriftRemoteException
        ? error.remoteCause
        : error;
    if (unwrapped is sqlite.SqliteException) {
      final int code = unwrapped.resultCode & 0xff;
      if (code == _sqliteFull || code == _sqliteIoErr) {
        return const StorageFailure(kind: StorageFailureKind.full);
      }
      if (code == _sqliteConstraint) {
        return const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      return const StorageFailure();
    }
    if (unwrapped is FileSystemException) {
      final int? code = unwrapped.osError?.errorCode;
      if (code == 28 || unwrapped.message.toLowerCase().contains('no space')) {
        return const StorageFailure(kind: StorageFailureKind.full);
      }
    }
    return const StorageFailure();
  }

  Object? _sqliteValue(Object? value) {
    if (value is bool) {
      return value ? 1 : 0;
    }
    return value;
  }

  Future<void> _verifyStaging(AppDatabase staging, RestorePlan plan) async {
    try {
      final List<QueryRow> fkRows = await staging.foreignKeyViolations();
      if (fkRows.isNotEmpty) {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      final row = await staging
          .customSelect('PRAGMA integrity_check')
          .getSingle();
      if (row.data.values.first != 'ok') {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      await _verifyCounts(staging, plan);
    } on AppFailure {
      rethrow;
    } on Exception catch (error) {
      final Object unwrapped = error is DriftRemoteException
          ? error.remoteCause
          : error;
      if (unwrapped is sqlite.SqliteException &&
          (unwrapped.resultCode & 0xff) == _sqliteFull) {
        throw const StorageFailure(kind: StorageFailureKind.full);
      }
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
  }

  Future<void> _verifyCounts(AppDatabase database, RestorePlan plan) async {
    for (final BackupTableSpec spec in backupPayloadTableSpecs) {
      final row = await database
          .customSelect('SELECT COUNT(*) AS c FROM ${spec.tableName}')
          .getSingle();
      final int actual = row.data.values.first! as int;
      final int expected = plan.counts[spec.payloadKey] ?? 0;
      if (actual != expected) {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
    }
  }

  Future<void> _installSearchSchema(AppDatabase staging) async {
    await staging.installSearchSchema();
    await staging.checkFtsIntegrity();
    await staging.optimize();
  }

  Future<void> _verifyLiveDatabase(
    AppDatabase database,
    RestorePlan plan,
  ) async {
    final row = await database
        .customSelect('PRAGMA integrity_check')
        .getSingle();
    if (row.data.values.first != 'ok') {
      throw const StorageFailure(kind: StorageFailureKind.corrupt);
    }
    if ((await database.foreignKeyViolations()).isNotEmpty) {
      throw const StorageFailure(kind: StorageFailureKind.corrupt);
    }
    await database.checkFtsIntegrity();
    await _verifyCounts(database, plan);
    await database.optimize();
  }
}
