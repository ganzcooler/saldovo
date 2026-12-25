import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/backup_app_info.dart';
import '../domain/backup_crypto_engine.dart';
import '../domain/backup_export_models.dart';
import '../domain/backup_file_actions.dart';
import '../domain/backup_format.dart';
import '../domain/backup_snapshot_reader.dart';
import '../domain/backup_status_repository.dart';
import '../domain/backup_storage_preflight.dart';
import '../domain/backup_temp_store.dart';

/// Orchestrates preflight, snapshot read, isolate encryption, cache file,
/// Share/SAF delivery and device-bound last-backup status.
class BackupExportService {
  BackupExportService({
    required this.snapshotReader,
    required this.cryptoEngine,
    required this.tempStore,
    required this.fileActions,
    required this.statusRepository,
    required this.storagePreflight,
    required this.appInfoReader,
    required this.clock,
    this.schemaVersion = AppDatabase.currentSchemaVersion,
  });

  final BackupSnapshotReader snapshotReader;
  final BackupCryptoEngine cryptoEngine;
  final BackupTempStore tempStore;
  final BackupFileActions fileActions;
  final BackupStatusRepository statusRepository;
  final BackupStoragePreflight storagePreflight;
  final BackupAppInfoReader appInfoReader;
  final DateTime Function() clock;
  final int schemaVersion;
  final AppLogger _logger = AppLogger('backup');

  static const String _shareTitle = 'Saldovo Backup';

  Future<BackupExportOutcome> export({
    required String passphrase,
    required BackupExportTarget target,
    required BackupCancelToken cancelToken,
    void Function(BackupExportPhase phase)? onPhase,
    void Function()? onSystemActionStarting,
  }) async {
    try {
      cancelToken.throwIfCancelled();
      final int databaseBytes = await snapshotReader.estimatedDatabaseBytes();
      final BackupStoragePreflightResult preflight = await storagePreflight
          .check(estimatedBytes: estimateBackupRequiredBytes(databaseBytes));
      if (!preflight.allowed) {
        throw const StorageFailure(kind: StorageFailureKind.full);
      }
      cancelToken.throwIfCancelled();

      onPhase?.call(BackupExportPhase.encrypting);
      final snapshot = await snapshotReader.readSnapshot();
      cancelToken.throwIfCancelled();
      final BackupAppInfo appInfo = await appInfoReader.read();
      final DateTime now = clock().toUtc();
      final encrypted = await cryptoEngine.encrypt(
        BackupEncryptionRequest(
          passphrase: passphrase,
          snapshot: snapshot,
          metadata: BackupMetadata(
            createdAt: now,
            exportedAt: now,
            appVersion: appInfo.version,
            buildNumber: appInfo.buildNumber,
            schemaVersion: schemaVersion,
          ),
        ),
        cancelToken: cancelToken,
      );
      cancelToken.throwIfCancelled();

      onPhase?.call(BackupExportPhase.preparingFile);
      final PreparedBackupFile prepared = await tempStore.write(
        encrypted.fileName,
        encrypted.bytes,
      );
      try {
        cancelToken.throwIfCancelled();
        onSystemActionStarting?.call();
        final BackupFileOutcome outcome = target == BackupExportTarget.share
            ? await fileActions.share(
                path: prepared.path,
                fileName: encrypted.fileName,
                title: _shareTitle,
              )
            : await fileActions.saveToFile(
                path: prepared.path,
                fileName: encrypted.fileName,
                bytes: encrypted.bytes,
                title: _shareTitle,
              );
        if (outcome != BackupFileOutcome.success) {
          return const BackupExportOutcome.cancelled();
        }
        final DateTime savedAt = clock().toUtc();
        await statusRepository.writeLastBackupAt(savedAt);
        return BackupExportOutcome.success(
          fileName: encrypted.fileName,
          lastBackupAt: savedAt,
        );
      } finally {
        try {
          await tempStore.delete(prepared.path);
        } on Object {
          // Stale cache files are also cleaned on next app start.
        }
      }
    } on BackupExportCancelled {
      rethrow;
    } on AppFailure catch (error, stackTrace) {
      _logger.warning(
        'backup.export_failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'backup.export_failed',
        error: error,
        stackTrace: stackTrace,
      );
      throw const StorageFailure();
    }
  }
}
