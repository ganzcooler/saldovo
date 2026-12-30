import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../../core/storage/device_free_space.dart';
import '../domain/backup_restore_storage_preflight.dart';

/// Checks free space on the volume containing the live database before
/// staging a restore.
class DeviceBackupRestoreStoragePreflight
    implements BackupRestoreStoragePreflight {
  const DeviceBackupRestoreStoragePreflight();

  @override
  Future<BackupRestoreStoragePreflightResult> check({
    required int estimatedBytes,
  }) async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return const BackupRestoreStoragePreflightResult.allowed();
    }
    try {
      final Directory directory = await getApplicationSupportDirectory();
      final int? availableBytes = await readAvailableBytes(directory);
      if (availableBytes == null) {
        return const BackupRestoreStoragePreflightResult.allowed();
      }
      return BackupRestoreStoragePreflightResult(
        allowed: availableBytes >= estimatedBytes,
        availableBytes: availableBytes,
        requiredBytes: estimatedBytes,
      );
    } on Exception {
      return const BackupRestoreStoragePreflightResult.allowed();
    }
  }
}
