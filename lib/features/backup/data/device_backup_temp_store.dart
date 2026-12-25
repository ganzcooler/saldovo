import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/backup_temp_store.dart';

/// Writes encrypted backups only into `getTemporaryDirectory()/backups/`.
///
/// The Android cache directory is excluded from Auto Backup/Device Transfer
/// and is cleared on next app start if a previous export crashed.
class DeviceBackupTempStore implements BackupTempStore {
  DeviceBackupTempStore({Future<Directory> Function()? temporaryDirectory})
    : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  final Future<Directory> Function() _temporaryDirectory;

  @override
  Future<PreparedBackupFile> write(String fileName, Uint8List bytes) async {
    try {
      final Directory temp = await _temporaryDirectory();
      final Directory backups = Directory(p.join(temp.path, 'backups'));
      await backups.create(recursive: true);
      final File file = File(p.join(backups.path, fileName));
      await file.writeAsBytes(bytes, flush: true);
      return PreparedBackupFile(path: file.path, fileName: fileName);
    } on FileSystemException catch (error) {
      if (_isNoSpace(error)) {
        throw const StorageFailure(kind: StorageFailureKind.full);
      }
      throw const StorageFailure();
    } on StorageFailure {
      rethrow;
    } on Object {
      throw const StorageFailure();
    }
  }

  bool _isNoSpace(FileSystemException error) {
    final int? code = error.osError?.errorCode;
    if (code == 28) {
      return true;
    }
    return error.message.toLowerCase().contains('no space');
  }

  @override
  Future<void> delete(String path) async {
    try {
      final File file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } on Object {
      // Best-effort cleanup; stale files are removed on next app start.
    }
  }

  @override
  Future<void> cleanupStale() async {
    try {
      final Directory temp = await _temporaryDirectory();
      await _clearDirectory(Directory(p.join(temp.path, 'backups')));
      // share_plus copies shared files into cache/share_plus for its
      // FileProvider; remove leftovers from earlier runs as well.
      await _clearDirectory(Directory(p.join(temp.path, 'share_plus')));
    } on Object {
      // Cleanup must never block app startup.
    }
  }

  Future<void> _clearDirectory(Directory directory) async {
    try {
      if (!await directory.exists()) {
        return;
      }
      await for (final FileSystemEntity entity in directory.list(
        followLinks: false,
      )) {
        try {
          await entity.delete(recursive: true);
        } on Object {
          // Continue clearing other stale files.
        }
      }
    } on Object {
      // Ignore unavailable cache directories.
    }
  }
}
