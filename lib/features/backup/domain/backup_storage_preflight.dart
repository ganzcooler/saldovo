/// Conservative required-space estimate for a backup export: database size,
/// serialized/compressed working copies and the encrypted cache file.
int estimateBackupRequiredBytes(int databaseFileBytes) {
  final int databaseBytes = databaseFileBytes < 0 ? 0 : databaseFileBytes;
  final int estimate = databaseBytes * 3 + 16 * 1024 * 1024;
  const int minimum = 16 * 1024 * 1024;
  return estimate < minimum ? minimum : estimate;
}

class BackupStoragePreflightResult {
  const BackupStoragePreflightResult({
    required this.allowed,
    this.availableBytes,
    this.requiredBytes,
  });

  const BackupStoragePreflightResult.allowed()
    : allowed = true,
      availableBytes = null,
      requiredBytes = null;

  final bool allowed;
  final int? availableBytes;
  final int? requiredBytes;
}

abstract interface class BackupStoragePreflight {
  Future<BackupStoragePreflightResult> check({required int estimatedBytes});
}
