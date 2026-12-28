/// Device-bound backup status; stored outside the exportable database.
abstract interface class BackupStatusRepository {
  Future<DateTime?> readLastBackupAt();

  Future<void> writeLastBackupAt(DateTime value);
}
