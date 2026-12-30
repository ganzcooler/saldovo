import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../../core/storage/device_free_space.dart';
import '../domain/import_storage_preflight.dart';

/// Checks free space on the application-support volume before a large import.
/// Failures to query the filesystem are treated as allowed; SQLite's own
/// rollback/StorageFailure handling remains the final safety net.
class DeviceImportStoragePreflight implements ImportStoragePreflight {
  const DeviceImportStoragePreflight();

  @override
  Future<ImportStoragePreflightResult> check({
    required int estimatedBytes,
  }) async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return const ImportStoragePreflightResult.allowed();
    }
    try {
      final Directory directory = await getApplicationSupportDirectory();
      final int? availableBytes = await readAvailableBytes(directory);
      if (availableBytes == null) {
        return const ImportStoragePreflightResult.allowed();
      }
      return ImportStoragePreflightResult(
        allowed: availableBytes >= estimatedBytes,
        availableBytes: availableBytes,
        requiredBytes: estimatedBytes,
      );
    } on Exception {
      return const ImportStoragePreflightResult.allowed();
    }
  }
}
