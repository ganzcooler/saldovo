import '../../../core/database/app_database.dart';
import '../../../core/errors/storage_guard.dart';
import '../domain/data_reset_store.dart';

/// Runs the interruption-safe Data Reset and returns a fresh database.
abstract interface class DataResetRunner {
  Future<AppDatabase> reset();
}

/// Orchestrates the ordered, idempotent Data Reset steps.
///
/// `reset_pending` is written first and removed last. If any step fails or the
/// process dies, the next call repeats the whole sequence safely.
class DataResetService implements DataResetRunner {
  DataResetService({
    required this.store,
    required this.closeLiveDatabase,
    required this.openFreshDatabase,
  });

  final DataResetStore store;
  final Future<void> Function() closeLiveDatabase;
  final Future<AppDatabase> Function() openFreshDatabase;

  @override
  Future<AppDatabase> reset() {
    return guardStorage(() async {
      await store.markPending();
      await store.clearDeviceSettings();
      await store.deleteRestoreArtifacts();
      await closeLiveDatabase();
      await store.deleteLiveDatabase();
      await store.deleteLogs();
      await store.deleteBackupCache();

      AppDatabase? fresh;
      try {
        fresh = await openFreshDatabase();
        await fresh.ensureReady();
        await store.clearPending();
        return fresh;
      } on Exception {
        if (fresh != null) {
          try {
            await fresh.close();
          } on Exception {
            // Keep the original reset failure.
          }
        }
        rethrow;
      }
    });
  }
}
