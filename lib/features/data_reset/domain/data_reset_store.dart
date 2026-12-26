/// Device-local effects of a Data Reset.
///
/// Every operation is idempotent and may be repeated after a crash or retry.
abstract interface class DataResetStore {
  /// Whether a previous reset was interrupted and must be resumed.
  Future<bool> isPending();

  /// Records the device-local `reset_pending` marker.
  Future<void> markPending();

  /// Removes all device settings except the `reset_pending` marker.
  Future<void> clearDeviceSettings();

  /// Deletes restore journal, staging and pre-restore artifacts.
  Future<void> deleteRestoreArtifacts();

  /// Deletes the live database and its SQLite sidecar files.
  Future<void> deleteLiveDatabase();

  /// Deletes diagnostic logs and temporary diagnostic exports.
  Future<void> deleteLogs();

  /// Deletes cached backup files and shared backup copies.
  Future<void> deleteBackupCache();

  /// Removes the `reset_pending` marker once the fresh state exists.
  Future<void> clearPending();
}
