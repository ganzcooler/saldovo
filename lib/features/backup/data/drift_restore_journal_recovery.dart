import 'dart:io';

import '../../../core/database/app_database.dart';
import '../domain/backup_restore_models.dart';
import '../domain/backup_restore_store.dart';
import '../domain/restore_journal.dart';
import 'restore_file_system.dart';

/// Completes or rolls back interrupted restores before the app opens its
/// database. All operations are idempotent so bootstrap can retry them.
class DriftRestoreJournalRecovery implements BackupRestoreRecovery {
  DriftRestoreJournalRecovery({
    required this.fileSystem,
    RestoreDatabaseOpener? openDatabase,
  }) : openDatabase =
           openDatabase ?? ((File file) async => AppDatabase.open(file));

  final RestoreFileSystem fileSystem;
  final RestoreDatabaseOpener openDatabase;

  @override
  Future<void> recoverIfNeeded() async {
    final RestorePaths paths = await fileSystem.paths();
    RestoreJournal? journal;
    try {
      journal = await fileSystem.readJournal(paths.journal);
    } on Exception catch (error) {
      throw RestoreRecoveryFailure(cause: error);
    }
    if (journal == null) {
      return;
    }
    if (journal.livePath != paths.live ||
        journal.stagedPath != paths.staged ||
        journal.backupPath != paths.backup) {
      throw const RestoreRecoveryFailure();
    }
    try {
      switch (journal.state) {
        case RestoreJournalState.prepared:
          await _recoverPrepared(paths);
        case RestoreJournalState.swapping:
          await _recoverSwapping(paths);
        case RestoreJournalState.verifying:
          await _recoverVerifying(paths);
        case RestoreJournalState.done:
          await _finishSuccess(paths);
      }
    } on RestoreRecoveryFailure {
      rethrow;
    } on Exception catch (error) {
      throw RestoreRecoveryFailure(cause: error);
    }
  }

  Future<void> _recoverPrepared(RestorePaths paths) async {
    await fileSystem.deleteWithSidecars(paths.staged);
    await fileSystem.deleteWithSidecars(paths.backup);
    await fileSystem.deleteJournal(paths.journal);
  }

  Future<void> _recoverSwapping(RestorePaths paths) async {
    final bool liveExists = await fileSystem.exists(paths.live);
    final bool stagedExists = await fileSystem.exists(paths.staged);
    if (!liveExists && stagedExists) {
      // The old live database was already moved aside and the process died
      // right before or during the staging rename: finish the swap.
      await _moveDatabase(paths.staged, paths.live);
      if (await _verifyLive(paths.live)) {
        await _finishSuccess(paths);
        return;
      }
      await _rollback(paths);
      return;
    }
    if (liveExists && stagedExists) {
      // Both databases exist: the rename sequence never started (or left a
      // stale staging copy). Keep a verified live database, otherwise roll
      // back from the pre-restore copy.
      if (await _verifyLive(paths.live)) {
        await _finishSuccess(paths);
        return;
      }
      await _rollback(paths);
      return;
    }
    if (liveExists) {
      // Staging was already renamed onto live; verify and finish or roll back.
      if (await _verifyLive(paths.live)) {
        await _finishSuccess(paths);
        return;
      }
      await _rollback(paths);
      return;
    }
    // Neither live nor staging exists.
    if (await fileSystem.exists(paths.backup)) {
      await _moveDatabase(paths.backup, paths.live);
      await fileSystem.deleteJournal(paths.journal);
      return;
    }
    throw const RestoreRecoveryFailure();
  }

  Future<void> _recoverVerifying(RestorePaths paths) async {
    if (await _verifyLive(paths.live)) {
      await _finishSuccess(paths);
      return;
    }
    await _rollback(paths);
  }

  Future<void> _finishSuccess(RestorePaths paths) async {
    await fileSystem.deleteWithSidecars(paths.staged);
    await fileSystem.deleteWithSidecars(paths.backup);
    await fileSystem.deleteJournal(paths.journal);
  }

  Future<void> _rollback(RestorePaths paths) async {
    if (!await fileSystem.exists(paths.backup)) {
      throw const RestoreRecoveryFailure();
    }
    try {
      await fileSystem.deleteWithSidecars(paths.live);
      await fileSystem.deleteWithSidecars(paths.staged);
      await _moveDatabase(paths.backup, paths.live);
      await fileSystem.deleteJournal(paths.journal);
    } on RestoreRecoveryFailure {
      rethrow;
    } on Exception catch (error) {
      throw RestoreRecoveryFailure(cause: error);
    }
  }

  Future<void> _moveDatabase(String from, String to) async {
    await fileSystem.deleteWithSidecars(to);
    await fileSystem.rename(from, to);
    for (final String suffix in RestorePaths.sidecarSuffixes) {
      final String source = '$from$suffix';
      if (await fileSystem.exists(source)) {
        await fileSystem.rename(source, '$to$suffix');
      }
    }
  }

  Future<bool> _verifyLive(String path) async {
    if (!await fileSystem.exists(path)) {
      return false;
    }
    AppDatabase? database;
    try {
      database = await openDatabase(File(path));
      await database.ensureReady();
      final row = await database
          .customSelect('PRAGMA integrity_check')
          .getSingle();
      if (row.data.values.first != 'ok') {
        return false;
      }
      if ((await database.foreignKeyViolations()).isNotEmpty) {
        return false;
      }
      await database.checkFtsIntegrity();
      return true;
    } on Exception {
      return false;
    } finally {
      if (database != null) {
        try {
          await database.close();
        } on Exception {
          // Verification result is already decided.
        }
      }
    }
  }
}
