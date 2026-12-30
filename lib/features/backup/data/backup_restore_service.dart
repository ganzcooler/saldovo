import 'dart:io';
import 'dart:typed_data';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/backup_file_picker.dart';
import '../domain/backup_format.dart';
import '../domain/backup_payload_schema.dart';
import '../domain/backup_restore_crypto_engine.dart';
import '../domain/backup_restore_models.dart';
import '../domain/backup_restore_storage_preflight.dart';
import '../domain/backup_restore_store.dart';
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
      final Map<String, List<Map<String, Object?>>> tables = verified.tables;
      final Map<String, int> counts = <String, int>{};
      for (final BackupTableSpec spec in backupPayloadTableSpecs) {
        final int? count = verified.counts[spec.payloadKey];
        final List<Map<String, Object?>>? rows = tables[spec.payloadKey];
        if (count == null || rows == null || count != rows.length) {
          throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
        }
        counts[spec.payloadKey] = count;
      }
      return RestorePlan(
        preview: BackupHeaderPreview.fromHeader(header),
        tables: tables,
        counts: counts,
        sourceBytes: file.bytes.length,
        payloadBytes: verified.payloadBytes,
      );
    } on BackupRestoreCancelled {
      rethrow;
    } on AppFailure {
      rethrow;
    } on Exception catch (error, stackTrace) {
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
  }) async {
    try {
      cancelToken.throwIfCancelled();
      final int liveBytes = await store.estimatedDatabaseBytes();
      final int requiredBytes = estimateRestoreRequiredBytes(
        liveDatabaseBytes: liveBytes,
        backupFileBytes: plan.sourceBytes,
        decompressedPayloadBytes: plan.payloadBytes,
      );
      final BackupRestoreStoragePreflightResult preflight =
          await storagePreflight.check(estimatedBytes: requiredBytes);
      if (!preflight.allowed) {
        throw const StorageFailure(kind: StorageFailureKind.full);
      }
      cancelToken.throwIfCancelled();
      return await store.restore(
        plan,
        cancelToken: cancelToken,
        onPhase: onPhase ?? (RestorePhase _) {},
      );
    } on AppFailure {
      rethrow;
    } on BackupRestoreCancelled {
      rethrow;
    } on RestoreRollbackFailure {
      rethrow;
    } on RestoreRecoveryFailure {
      rethrow;
    } on Exception catch (error, stackTrace) {
      _logger.warning(
        'backup.restore_execute_failed',
        error: error,
        stackTrace: stackTrace,
      );
      throw _mapStorageFailure(error);
    }
  }

  StorageFailure _mapStorageFailure(Object error) {
    if (error is FileSystemException) {
      final int? code = error.osError?.errorCode;
      if (code == 28 || error.message.toLowerCase().contains('no space')) {
        return const StorageFailure(kind: StorageFailureKind.full);
      }
    }
    return const StorageFailure();
  }
}
