import 'dart:typed_data';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/backup_file_picker.dart';
import '../domain/backup_format.dart';
import '../domain/backup_payload_validation.dart';
import '../domain/backup_restore_crypto_engine.dart';
import '../domain/backup_restore_models.dart';
import '../domain/backup_restore_storage_preflight.dart';
import '../domain/backup_restore_store.dart';
import '../domain/backup_snapshot.dart';
import '../domain/backup_text.dart';

/// Orchestrates backup file selection, plaintext header preview, isolate
/// verification, space preflight and replace-all execution.
class BackupRestoreService {
  BackupRestoreService({
    required this.picker,
    required this.cryptoEngine,
    required this.store,
    required this.storagePreflight,
    this.currentSchemaVersion = AppDatabase.currentSchemaVersion,
  });

  final BackupFilePicker picker;
  final BackupRestoreCryptoEngine cryptoEngine;
  final BackupRestoreStore store;
  final BackupRestoreStoragePreflight storagePreflight;
  final int currentSchemaVersion;
  final AppLogger _logger = AppLogger('backup');

  Future<PickedBackupFile?> pickBackupFile() => picker.pickBackupFile();

  Future<PickedBackupFile?> retrieveLostBackupFile() =>
      picker.retrieveLostBackupFile();

  /// Parses plaintext header metadata without running a KDF and without
  /// exposing financial data or counts.
  BackupHeaderPreview previewFile(PickedBackupFile file) {
    final BackupHeader header = parseBackupHeader(
      Uint8List.fromList(file.bytes),
      currentSchemaVersion: currentSchemaVersion,
    );
    return BackupHeaderPreview.fromHeader(header);
  }

  Future<bool> hasExistingData() => store.hasExistingData();

  Future<RestorePlan> verify({
    required PickedBackupFile file,
    required String passphrase,
    required BackupRestoreCancelToken cancelToken,
    void Function(RestorePhase phase)? onPhase,
  }) async {
    onPhase?.call(RestorePhase.decrypting);
    try {
      cancelToken.throwIfCancelled();
      final BackupHeader header = parseBackupHeader(
        Uint8List.fromList(file.bytes),
        currentSchemaVersion: currentSchemaVersion,
      );
      final String normalizedPassphrase = normalizeBackupPassphrase(passphrase);
      final BackupRestoreCryptoResult verified = await cryptoEngine.verify(
        BackupRestoreCryptoRequest(
          bytes: file.bytes,
          passphrase: normalizedPassphrase,
          currentSchemaVersion: currentSchemaVersion,
        ),
        cancelToken: cancelToken,
      );
      cancelToken.throwIfCancelled();
      final Map<String, List<Map<String, Object?>>> tables =
          <String, List<Map<String, Object?>>>{
            for (final MapEntry<String, List<Map<String, Object?>>> entry
                in verified.tables.entries)
              entry.key: <Map<String, Object?>>[
                for (final Map<String, Object?> row in entry.value)
                  Map<String, Object?>.from(row),
              ],
          };
      final Map<String, int> counts = <String, int>{};
      for (final String key in backupPayloadTableKeys) {
        counts[key] = verified.counts[key] ?? tables[key]?.length ?? 0;
      }
      // Revalidate on the receiving side so an injected/buggy engine cannot
      // bypass count/reference validation.
      final Map<String, Object?> payload = <String, Object?>{
        'format': BackupFormat.payloadFormat,
        'formatVersion': header.formatVersion,
        'schemaVersion': header.schemaVersion > currentSchemaVersion
            ? header.schemaVersion
            : currentSchemaVersion,
        'counts': counts,
        'data': tables,
      };
      final ValidatedBackupPayload validated = validateBackupPayload(
        payload,
        currentSchemaVersion: currentSchemaVersion,
      );
      return RestorePlan(
        preview: BackupHeaderPreview.fromHeader(header),
        tables: validated.tables,
        counts: validated.counts,
        sourceFileName: file.fileName,
        sourceBytes: file.bytes.length,
      );
    } on BackupRestoreCancelled {
      rethrow;
    } on AppFailure {
      rethrow;
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'backup.restore_verify_failed',
        error: error,
        stackTrace: stackTrace,
      );
      throw const CryptoFailure(kind: CryptoFailureKind.generic);
    }
  }

  Future<RestoreExecutionOutcome> execute({
    required RestorePlan plan,
    required BackupRestoreCancelToken cancelToken,
    void Function(RestorePhase phase)? onPhase,
  }) {
    return guardStorage(() async {
      cancelToken.throwIfCancelled();
      final int liveBytes = await store.estimatedDatabaseBytes();
      final int requiredBytes = estimateRestoreRequiredBytes(
        liveDatabaseBytes: liveBytes,
        backupFileBytes: plan.sourceBytes,
      );
      final BackupRestoreStoragePreflightResult preflight =
          await storagePreflight.check(estimatedBytes: requiredBytes);
      if (!preflight.allowed) {
        throw const StorageFailure(kind: StorageFailureKind.full);
      }
      cancelToken.throwIfCancelled();
      return store.restore(
        plan,
        cancelToken: cancelToken,
        onPhase: onPhase ?? (RestorePhase _) {},
      );
    });
  }
}
