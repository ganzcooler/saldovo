import 'backup_restore_models.dart';

/// Staging import, atomic file swap, verification and journaling boundary.
abstract interface class BackupRestoreStore {
  /// Whether the live database currently contains any user data.
  Future<bool> hasExistingData();

  /// Live database footprint used by the storage preflight.
  Future<int> estimatedDatabaseBytes();

  /// Builds and verifies a staging database, then atomically swaps it into
  /// place. The live database is never partially imported. On failure the old
  /// database is restored and reattached before rethrowing.
  Future<RestoreExecutionOutcome> restore(
    RestorePlan plan, {
    required BackupRestoreCancelToken cancelToken,
    required void Function(RestorePhase phase) onPhase,
  });
}

/// Completes or rolls back an interrupted restore journal before bootstrap.
abstract interface class BackupRestoreRecovery {
  Future<void> recoverIfNeeded();
}
