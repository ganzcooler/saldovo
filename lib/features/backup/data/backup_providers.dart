import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/lifecycle/system_surface_guard.dart';
import '../domain/backup_app_info.dart';
import '../domain/backup_crypto_engine.dart';
import '../domain/backup_file_actions.dart';
import '../domain/backup_file_picker.dart';
import '../domain/backup_restore_crypto_engine.dart';
import '../domain/backup_restore_storage_preflight.dart';
import '../domain/backup_restore_store.dart';
import '../domain/backup_snapshot_reader.dart';
import '../domain/backup_status_repository.dart';
import '../domain/backup_storage_preflight.dart';
import '../domain/backup_temp_store.dart';
import './backup_export_service.dart';
import './backup_restore_service.dart';
import './device_backup_file_picker.dart';
import './device_backup_storage_preflight.dart';
import './device_backup_temp_store.dart';
import './device_restore_storage_preflight.dart';
import './drift_backup_restore_store.dart';
import './drift_backup_snapshot_reader.dart';
import './drift_restore_journal_recovery.dart';
import './isolate_backup_crypto_engine.dart';
import './isolate_backup_restore_engine.dart';
import './package_info_backup_app_info_reader.dart';
import './platform_backup_file_actions.dart';
import './restore_file_system.dart';
import './shared_preferences_backup_status_repository.dart';

part 'backup_providers.g.dart';

@Riverpod(keepAlive: true)
BackupSnapshotReader backupSnapshotReader(Ref ref) {
  return DriftBackupSnapshotReader(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
BackupCryptoEngine backupCryptoEngine(Ref ref) {
  return const IsolateBackupCryptoEngine();
}

@Riverpod(keepAlive: true)
BackupTempStore backupTempStore(Ref ref) {
  return DeviceBackupTempStore();
}

@Riverpod(keepAlive: true)
BackupFileActions backupFileActions(Ref ref) {
  return _GuardedBackupFileActions(
    PlatformBackupFileActions(),
    ref.watch(systemSurfaceGuardProvider),
  );
}

@Riverpod(keepAlive: true)
BackupStatusRepository backupStatusRepository(Ref ref) {
  return const SharedPreferencesBackupStatusRepository();
}

@Riverpod(keepAlive: true)
BackupStoragePreflight backupStoragePreflight(Ref ref) {
  return const DeviceBackupStoragePreflight();
}

@Riverpod(keepAlive: true)
BackupAppInfoReader backupAppInfoReader(Ref ref) {
  return const PackageInfoBackupAppInfoReader();
}

@Riverpod(keepAlive: true)
BackupExportService backupExportService(Ref ref) {
  return BackupExportService(
    snapshotReader: ref.watch(backupSnapshotReaderProvider),
    cryptoEngine: ref.watch(backupCryptoEngineProvider),
    tempStore: ref.watch(backupTempStoreProvider),
    fileActions: ref.watch(backupFileActionsProvider),
    statusRepository: ref.watch(backupStatusRepositoryProvider),
    storagePreflight: ref.watch(backupStoragePreflightProvider),
    appInfoReader: ref.watch(backupAppInfoReaderProvider),
    clock: DateTime.now,
  );
}

@Riverpod(keepAlive: true)
Future<DateTime?> lastBackupAt(Ref ref) {
  return ref.watch(backupStatusRepositoryProvider).readLastBackupAt();
}

@Riverpod(keepAlive: true)
BackupFilePicker backupFilePicker(Ref ref) {
  return _GuardedBackupFilePicker(
    const DeviceBackupFilePicker(),
    ref.watch(systemSurfaceGuardProvider),
  );
}

@Riverpod(keepAlive: true)
BackupRestoreCryptoEngine backupRestoreCryptoEngine(Ref ref) {
  return const IsolateBackupRestoreCryptoEngine();
}

@Riverpod(keepAlive: true)
RestoreFileSystem restoreFileSystem(Ref ref) {
  return RestoreFileSystem();
}

@Riverpod(keepAlive: true)
BackupRestoreRecovery backupRestoreRecovery(Ref ref) {
  final RestoreFileSystem fileSystem = ref.watch(restoreFileSystemProvider);
  return DriftRestoreJournalRecovery(fileSystem: fileSystem);
}

@Riverpod(keepAlive: true)
BackupRestoreStoragePreflight backupRestoreStoragePreflight(Ref ref) {
  return const DeviceBackupRestoreStoragePreflight();
}

@Riverpod(keepAlive: true)
BackupRestoreStore backupRestoreStore(Ref ref) {
  return DriftBackupRestoreStore(
    fileSystem: ref.watch(restoreFileSystemProvider),
    readLiveDatabase: () async => ref.read(appDatabaseProvider),
    onDatabaseReplaced: (AppDatabase database) async {
      ref.read(databaseHolderProvider.notifier).attach(database);
    },
  );
}

@Riverpod(keepAlive: true)
BackupRestoreService backupRestoreService(Ref ref) {
  return BackupRestoreService(
    picker: ref.watch(backupFilePickerProvider),
    cryptoEngine: ref.watch(backupRestoreCryptoEngineProvider),
    store: ref.watch(backupRestoreStoreProvider),
    storagePreflight: ref.watch(backupRestoreStoragePreflightProvider),
  );
}

/// Marks Share-Sheet/SAF as active system surfaces so App Lock does not lock
/// while the system picker or share sheet is in the foreground.
class _GuardedBackupFileActions implements BackupFileActions {
  const _GuardedBackupFileActions(this._delegate, this._guard);

  final BackupFileActions _delegate;
  final SystemSurfaceGuard _guard;

  @override
  Future<BackupFileOutcome> share({
    required String path,
    required String fileName,
    required String title,
  }) {
    return _guard.run(
      () => _delegate.share(path: path, fileName: fileName, title: title),
    );
  }

  @override
  Future<BackupFileOutcome> saveToFile({
    required String path,
    required String fileName,
    required Uint8List bytes,
    required String title,
  }) {
    return _guard.run(
      () => _delegate.saveToFile(
        path: path,
        fileName: fileName,
        bytes: bytes,
        title: title,
      ),
    );
  }
}

/// Marks the SAF picker as an active system surface so App Lock does not lock
/// while the picker is open.
class _GuardedBackupFilePicker implements BackupFilePicker {
  const _GuardedBackupFilePicker(this._delegate, this._guard);

  final BackupFilePicker _delegate;
  final SystemSurfaceGuard _guard;

  @override
  Future<PickedBackupFile?> pickBackupFile() {
    return _guard.run(_delegate.pickBackupFile);
  }

  @override
  Future<PickedBackupFile?> retrieveLostBackupFile() {
    return _delegate.retrieveLostBackupFile();
  }
}
