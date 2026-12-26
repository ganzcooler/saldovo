import 'backup_restore_models.dart';

class BackupRestoreCryptoRequest {
  const BackupRestoreCryptoRequest({
    required this.bytes,
    required this.passphrase,
    this.currentSchemaVersion,
  });

  final List<int> bytes;
  final String passphrase;
  final int? currentSchemaVersion;
}

class BackupRestoreCryptoResult {
  const BackupRestoreCryptoResult({
    required this.tables,
    required this.counts,
    this.payloadBytes = 0,
  });

  final Map<String, List<Map<String, Object?>>> tables;
  final Map<String, int> counts;
  final int payloadBytes;
}

/// Decrypts, decompresses, parses, migrates and validates a backup off the UI
/// isolate. Implementations release all key material after the operation.
abstract interface class BackupRestoreCryptoEngine {
  Future<BackupRestoreCryptoResult> verify(
    BackupRestoreCryptoRequest request, {
    BackupRestoreCancelToken? cancelToken,
  });
}
