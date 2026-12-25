import 'dart:typed_data';

class PreparedBackupFile {
  const PreparedBackupFile({required this.path, required this.fileName});

  final String path;
  final String fileName;
}

/// Writes only the encrypted file into the app cache and cleans stale files.
abstract interface class BackupTempStore {
  Future<PreparedBackupFile> write(String fileName, Uint8List bytes);

  Future<void> delete(String path);

  /// Removes cached backup temp files left behind by earlier runs.
  Future<void> cleanupStale();
}
