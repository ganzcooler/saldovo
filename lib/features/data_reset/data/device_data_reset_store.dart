import 'dart:io';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/storage/app_storage_paths.dart';
import '../domain/data_reset_store.dart';

/// Local device implementation of [DataResetStore].
///
/// The `reset_pending` marker is deliberately kept while every other
/// SharedPreferences key is removed so an interruption can always be resumed.
class DeviceDataResetStore implements DataResetStore {
  DeviceDataResetStore({this.supportDirectory, this.temporaryDirectory});

  static const String resetPendingKey = 'reset_pending';

  final Future<Directory> Function()? supportDirectory;
  final Future<Directory> Function()? temporaryDirectory;
  Directory? _fallbackSupport;
  Directory? _fallbackTemp;

  static Future<Directory> _defaultSupportDirectory() async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return Directory.systemTemp.createTempSync('saldovo-reset-support-');
    }
    try {
      return await getApplicationSupportDirectory();
    } on MissingPluginException {
      return Directory.systemTemp.createTempSync('saldovo-reset-support-');
    }
  }

  static Future<Directory> _defaultTemporaryDirectory() async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return Directory.systemTemp.createTempSync('saldovo-reset-temp-');
    }
    try {
      return await getTemporaryDirectory();
    } on MissingPluginException {
      return Directory.systemTemp.createTempSync('saldovo-reset-temp-');
    }
  }

  Future<Directory> _support() async {
    final Future<Directory> Function()? resolver = supportDirectory;
    if (resolver != null) {
      final Directory directory = await resolver();
      await directory.create(recursive: true);
      return directory;
    }
    return _fallbackSupport ??= await _defaultSupportDirectory();
  }

  Future<Directory> _temp() async {
    final Future<Directory> Function()? resolver = temporaryDirectory;
    if (resolver != null) {
      final Directory directory = await resolver();
      await directory.create(recursive: true);
      return directory;
    }
    return _fallbackTemp ??= await _defaultTemporaryDirectory();
  }

  @override
  Future<bool> isPending() {
    return guardStorage(() async {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      return preferences.getBool(resetPendingKey) ?? false;
    });
  }

  @override
  Future<void> markPending() {
    return guardStorage(() async {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final bool saved = await preferences.setBool(resetPendingKey, true);
      if (!saved) {
        throw const StorageFailure();
      }
    });
  }

  @override
  Future<void> clearDeviceSettings() {
    return guardStorage(() async {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final List<String> keys = preferences
          .getKeys()
          .where((String key) => key != resetPendingKey)
          .toList();
      for (final String key in keys) {
        final bool removed = await preferences.remove(key);
        if (!removed) {
          throw const StorageFailure();
        }
      }
    });
  }

  @override
  Future<void> deleteRestoreArtifacts() {
    return guardStorage(() async {
      final Directory support = await _support();
      final RestorePaths paths = RestorePaths.inDirectory(support.path);
      await _deleteWithSidecars(paths.staged);
      await _deleteWithSidecars(paths.backup);
      await _deleteFile(paths.journal);
    });
  }

  @override
  Future<void> deleteLiveDatabase() {
    return guardStorage(() async {
      final Directory support = await _support();
      final RestorePaths paths = RestorePaths.inDirectory(support.path);
      await _deleteWithSidecars(paths.live);
    });
  }

  @override
  Future<void> deleteLogs() {
    return guardStorage(() async {
      final Directory support = await _support();
      await _deleteDirectory(
        Directory(p.join(support.path, AppStoragePaths.logsDirectoryName)),
      );

      final Directory temp = await _temp();
      if (await temp.exists()) {
        await for (final FileSystemEntity entity in temp.list(
          followLinks: false,
        )) {
          if (entity is File &&
              p
                  .basename(entity.path)
                  .startsWith(AppStoragePaths.diagnosticsExportPrefix)) {
            await entity.delete();
          }
        }
      }
    });
  }

  @override
  Future<void> deleteBackupCache() {
    return guardStorage(() async {
      final Directory temp = await _temp();
      await _deleteDirectory(
        Directory(p.join(temp.path, AppStoragePaths.backupCacheDirectoryName)),
      );
      await _deleteDirectory(
        Directory(p.join(temp.path, AppStoragePaths.sharedCacheDirectoryName)),
      );
    });
  }

  @override
  Future<void> clearPending() {
    return guardStorage(() async {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final bool existed = preferences.containsKey(resetPendingKey);
      final bool removed = await preferences.remove(resetPendingKey);
      if (existed && !removed) {
        throw const StorageFailure();
      }
    });
  }

  Future<void> _deleteFile(String path) async {
    final File file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<void> _deleteWithSidecars(String databasePath) async {
    await _deleteFile(databasePath);
    for (final String sidecar in RestorePaths.sidecars(databasePath)) {
      await _deleteFile(sidecar);
    }
  }

  Future<void> _deleteDirectory(Directory directory) async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }
}
