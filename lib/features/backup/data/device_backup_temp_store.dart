import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/app_storage_paths.dart';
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
    File? target;
    try {
      final Directory temp = await _temporaryDirectory();
      final Directory backups = Directory(
        p.join(temp.path, AppStoragePaths.backupCacheDirectoryName),
      );
      await backups.create(recursive: true);
      target = File(p.join(backups.path, fileName));
      await target.writeAsBytes(bytes, flush: true);
      return PreparedBackupFile(path: target.path, fileName: fileName);
    } on FileSystemException catch (error) {
      await _deletePartial(target);
      if (_isNoSpace(error)) {
        throw const StorageFailure(kind: StorageFailureKind.full);
      }
      throw const StorageFailure();
    } on StorageFailure {
      await _deletePartial(target);
      rethrow;
    } on Exception {
      await _deletePartial(target);
      throw const StorageFailure();
    }
  }

  Future<void> _deletePartial(File? file) async {
    if (file == null) {
      return;
    }
    try {
      if (await file.exists()) {
        await file.delete();
      } else if (await FileSystemEntity.isDirectory(file.path)) {
        await Directory(file.path).delete(recursive: true);
      }
    } on FileSystemException {
      // Best-effort cleanup; next-start cleanup remains the safety net.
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
    } on FileSystemException {
      // Best-effort cleanup; stale files are removed on next app start.
    }
  }

  @override
  Future<void> cleanupStale() async {
    try {
      final Directory temp = await _temporaryDirectory();
      await _clearDirectory(
        Directory(p.join(temp.path, AppStoragePaths.backupCacheDirectoryName)),
      );
      // share_plus copies shared files into its cache directory for its
      // FileProvider; remove leftovers from earlier runs as well.
      await _clearDirectory(
        Directory(p.join(temp.path, AppStoragePaths.sharedCacheDirectoryName)),
      );
    } on Exception {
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
        } on FileSystemException {
          // Continue clearing other stale files.
        }
      }
    } on FileSystemException {
      // Ignore unavailable cache directories.
    }
  }
}
