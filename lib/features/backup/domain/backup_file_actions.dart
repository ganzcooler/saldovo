import 'dart:typed_data';

enum BackupFileOutcome { success, cancelled, unavailable }

/// System surface bridge for sharing or saving a prepared encrypted backup.
abstract interface class BackupFileActions {
  Future<BackupFileOutcome> share({
    required String path,
    required String fileName,
    required String title,
  });

  Future<BackupFileOutcome> saveToFile({
    required String path,
    required String fileName,
    required Uint8List bytes,
    required String title,
  });
}
