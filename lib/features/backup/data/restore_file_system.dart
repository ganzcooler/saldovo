import 'dart:io';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import '../../../core/storage/app_storage_paths.dart';
import '../domain/restore_journal.dart';

export '../../../core/storage/app_storage_paths.dart' show RestorePaths;

typedef RestoreDatabaseOpener = Future<AppDatabase> Function(File file);

/// File operations for restore staging, swap and journal recovery.
///
/// Kept as an injectable object so recovery tests can fail specific
/// filesystem steps (for example a failing rollback rename).
class RestoreFileSystem {
  RestoreFileSystem({this.supportDirectory});

  final Future<Directory> Function()? supportDirectory;
  Directory? _fallbackDirectory;

  Future<Directory> _resolveSupportDirectory() async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      // Platform-channel-free widget tests have no path_provider instance.
      // Production always resolves the real app support directory.
      return _fallbackDirectory ??= Directory.systemTemp.createTempSync(
        'saldovo-test-support-',
      );
    }
    try {
      return await getApplicationSupportDirectory();
    } on MissingPluginException {
      return _fallbackDirectory ??= Directory.systemTemp.createTempSync(
        'saldovo-test-support-',
      );
    }
  }

  Future<RestorePaths> paths() async {
    final Directory support =
        await (supportDirectory?.call() ?? _resolveSupportDirectory());
    support.createSync(recursive: true);
    return RestorePaths.inDirectory(support.path);
  }

  Future<bool> exists(String path) async => File(path).existsSync();

  Future<int> length(String path) async => File(path).lengthSync();

  Future<String?> readString(String path) async {
    final File file = File(path);
    if (!file.existsSync()) {
      return null;
    }
    return file.readAsStringSync();
  }

  Future<void> writeString(String path, String content) async {
    final File file = File(path);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content, flush: true);
  }

  Future<void> rename(String from, String to) async {
    final File source = File(from);
    final File target = File(to);
    target.parent.createSync(recursive: true);
    source.renameSync(target.path);
  }

  Future<void> delete(String path) async {
    final File file = File(path);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }

  Future<void> deleteWithSidecars(String databasePath) async {
    await delete(databasePath);
    for (final String sidecar in RestorePaths.sidecars(databasePath)) {
      await delete(sidecar);
    }
  }

  Future<RestoreJournal?> readJournal(String path) async {
    final String? text = await readString(path);
    if (text == null) {
      return null;
    }
    final RestoreJournal journal = RestoreJournal.decode(text);
    return journal;
  }

  Future<void> writeJournal(String path, RestoreJournal journal) {
    return writeString(path, journal.encode());
  }

  Future<void> deleteJournal(String path) => delete(path);
}
