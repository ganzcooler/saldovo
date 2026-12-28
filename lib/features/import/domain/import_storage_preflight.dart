/// Conservative required-space estimate for a CSV import: raw bytes, SQLite
/// row/FTS overhead and a safety margin. No temporary working copy is written,
/// but the estimate stays conservative for storage-full preflight checks.
int estimateImportRequiredBytes(int fileSizeBytes) {
  return fileSizeBytes * 4 + 16 * 1024 * 1024;
}

class ImportStoragePreflightResult {
  const ImportStoragePreflightResult({
    required this.allowed,
    this.availableBytes,
    this.requiredBytes,
  });

  const ImportStoragePreflightResult.allowed()
    : allowed = true,
      availableBytes = null,
      requiredBytes = null;

  final bool allowed;
  final int? availableBytes;
  final int? requiredBytes;
}

abstract interface class ImportStoragePreflight {
  Future<ImportStoragePreflightResult> check({required int estimatedBytes});
}
