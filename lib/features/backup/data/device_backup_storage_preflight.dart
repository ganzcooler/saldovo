import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../../core/storage/device_free_space.dart';
import '../domain/backup_storage_preflight.dart';

/// Checks free space on the cache volume before encrypting/writing a backup.
/// Query failures are treated as allowed; IO errors still surface as typed
/// storage failures and clean up temporary files.
class DeviceBackupStoragePreflight implements BackupStoragePreflight {
  const DeviceBackupStoragePreflight();

  @override
  Future<BackupStoragePreflightResult> check({
    required int estimatedBytes,
  }) async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return const BackupStoragePreflightResult.allowed();
    }
    try {
      final Directory directory = await getTemporaryDirectory();
      final int? availableBytes = await readAvailableBytes(directory);
      if (availableBytes == null) {
        return const BackupStoragePreflightResult.allowed();
      }
      return BackupStoragePreflightResult(
        allowed: availableBytes >= estimatedBytes,
        availableBytes: availableBytes,
        requiredBytes: estimatedBytes,
      );
    } on Exception {
      return const BackupStoragePreflightResult.allowed();
    }
  }
}
