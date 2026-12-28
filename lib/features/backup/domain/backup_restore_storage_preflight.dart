class BackupRestoreStoragePreflightResult {
  const BackupRestoreStoragePreflightResult({
    required this.allowed,
    this.availableBytes,
    this.requiredBytes,
  });

  const BackupRestoreStoragePreflightResult.allowed()
    : allowed = true,
      availableBytes = null,
      requiredBytes = null;

  final bool allowed;
  final int? availableBytes;
  final int? requiredBytes;
}

abstract interface class BackupRestoreStoragePreflight {
  Future<BackupRestoreStoragePreflightResult> check({
    required int estimatedBytes,
  });
}

/// Conservative free-space estimate before staging/swap.
///
/// Keeps a staging copy, working space and the pre-restore backup path free.
int estimateRestoreRequiredBytes({
  required int liveDatabaseBytes,
  required int backupFileBytes,
  int decompressedPayloadBytes = 0,
}) {
  final int live = liveDatabaseBytes < 0 ? 0 : liveDatabaseBytes;
  final int backup = backupFileBytes < 0 ? 0 : backupFileBytes;
  final int payload = decompressedPayloadBytes < 0
      ? 0
      : decompressedPayloadBytes;
  final int base = live * 2 + backup + payload * 2;
  final int stagingAndPayload = backup * 4 + 16 * 1024 * 1024;
  return base > stagingAndPayload ? base : stagingAndPayload;
}
