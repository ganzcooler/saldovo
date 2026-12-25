import 'dart:io';

import 'package:path_provider/path_provider.dart';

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
      final ProcessResult result = await Process.run('df', <String>[
        '-k',
        directory.path,
      ]);
      if (result.exitCode != 0) {
        return const ImportStoragePreflightResult.allowed();
      }
      final List<String> lines = result.stdout
          .toString()
          .trim()
          .split('\n')
          .where((String line) => line.trim().isNotEmpty)
          .toList(growable: false);
      if (lines.length < 2) {
        return const ImportStoragePreflightResult.allowed();
      }
      final List<String> fields = lines.last.trim().split(RegExp(r'\s+'));
      if (fields.length < 4) {
        return const ImportStoragePreflightResult.allowed();
      }
      final int? availableKb = int.tryParse(fields[3]);
      if (availableKb == null) {
        return const ImportStoragePreflightResult.allowed();
      }
      final int availableBytes = availableKb * 1024;
      return ImportStoragePreflightResult(
        allowed: availableBytes >= estimatedBytes,
        availableBytes: availableBytes,
        requiredBytes: estimatedBytes,
      );
    } on Object {
      return const ImportStoragePreflightResult.allowed();
    }
  }
}
