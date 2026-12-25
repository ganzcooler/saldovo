import 'dart:io';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../errors/app_failure.dart';
import '../errors/storage_guard.dart';
import '../storage/app_storage_paths.dart';

part 'diagnostics_log_store.g.dart';

/// A single local log file read from the on-device log directory.
class DiagnosticsLogFile {
  const DiagnosticsLogFile({required this.name, required this.content});

  final String name;
  final String content;
}

/// Summary of the local diagnostic logs without exposing financial data.
class DiagnosticsLogSummary {
  const DiagnosticsLogSummary({
    required this.entryCount,
    required this.files,
    this.lastErrorType,
  });

  final int entryCount;
  final List<DiagnosticsLogFile> files;

  /// Technical error type parsed from the newest log entry with an error.
  final String? lastErrorType;

  bool get isEmpty => entryCount == 0;
}

typedef SupportDirectoryResolver = Future<Directory> Function();
typedef DeleteDirectory = Future<void> Function(Directory directory);

/// Local storage boundary for diagnostic logs.
abstract interface class DiagnosticsLogStore {
  Future<DiagnosticsLogSummary> read();

  Future<void> deleteAll();
}

/// Device implementation reading and deleting the same rotating log files the
/// release logger writes to.
class DeviceDiagnosticsLogStore implements DiagnosticsLogStore {
  DeviceDiagnosticsLogStore({
    this.supportDirectory,
    DeleteDirectory? deleteDirectory,
  }) : _deleteDirectory = deleteDirectory ?? _defaultDeleteDirectory;

  final SupportDirectoryResolver? supportDirectory;
  final DeleteDirectory _deleteDirectory;
  Directory? _fallbackSupport;

  static final RegExp _errorPattern = RegExp(r'error=([A-Za-z0-9_$<>.,]+)');
  static final RegExp _recordStartPattern = RegExp(
    r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z \[',
  );

  static Future<void> _defaultDeleteDirectory(Directory directory) async {
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  }

  static Future<Directory> _defaultSupportDirectory() async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return Directory.systemTemp.createTempSync(
        'saldovo-diagnostics-support-',
      );
    }
    try {
      return await getApplicationSupportDirectory();
    } on MissingPluginException {
      return Directory.systemTemp.createTempSync(
        'saldovo-diagnostics-support-',
      );
    }
  }

  Future<Directory> _support() async {
    final SupportDirectoryResolver? resolver = supportDirectory;
    if (resolver != null) {
      final Directory directory = await resolver();
      await directory.create(recursive: true);
      return directory;
    }
    return _fallbackSupport ??= await _defaultSupportDirectory();
  }

  Future<Directory> _logsDirectory() async {
    final Directory support = await _support();
    return Directory(p.join(support.path, AppStoragePaths.logsDirectoryName));
  }

  @override
  Future<DiagnosticsLogSummary> read() {
    return guardStorage(() async {
      final Directory logsDirectory = await _logsDirectory();
      if (!logsDirectory.existsSync()) {
        return const DiagnosticsLogSummary(
          entryCount: 0,
          files: <DiagnosticsLogFile>[],
        );
      }
      final List<File> logFiles = logsDirectory
          .listSync(followLinks: false)
          .whereType<File>()
          .where((File file) => file.path.endsWith('.log'))
          .toList();
      logFiles.sort((File a, File b) {
        final int modified = a.lastModifiedSync().compareTo(
          b.lastModifiedSync(),
        );
        return modified != 0 ? modified : a.path.compareTo(b.path);
      });

      final List<DiagnosticsLogFile> files = <DiagnosticsLogFile>[];
      int entryCount = 0;
      String? lastErrorType;
      for (final File file in logFiles) {
        final String content = file.readAsStringSync();
        files.add(
          DiagnosticsLogFile(name: p.basename(file.path), content: content),
        );
        final List<String> lines = content
            .split('\n')
            .where((String line) => line.trim().isNotEmpty)
            .toList();
        final List<String> entries = lines.any(_recordStartPattern.hasMatch)
            ? lines.where(_recordStartPattern.hasMatch).toList()
            : lines;
        for (final String line in entries) {
          entryCount++;
          final RegExpMatch? match = _errorPattern.firstMatch(line);
          if (match != null) {
            lastErrorType = match.group(1);
          }
        }
      }
      return DiagnosticsLogSummary(
        entryCount: entryCount,
        files: files,
        lastErrorType: lastErrorType,
      );
    });
  }

  @override
  Future<void> deleteAll() {
    return guardStorage(() async {
      final Directory logsDirectory = await _logsDirectory();
      if (!logsDirectory.existsSync()) {
        return;
      }
      final Directory trash = Directory(
        '${logsDirectory.path}.delete-'
        '${DateTime.now().microsecondsSinceEpoch}',
      );
      logsDirectory.renameSync(trash.path);
      try {
        if (trash.existsSync()) {
          await _deleteDirectory(trash);
        }
      } on Object {
        // Put the logs back so a failed delete leaves every entry untouched.
        try {
          if (!logsDirectory.existsSync() && trash.existsSync()) {
            trash.renameSync(logsDirectory.path);
          }
        } on Object {
          // Keep the original storage failure.
        }
        throw const StorageFailure();
      }
    });
  }
}

@Riverpod(keepAlive: true)
DiagnosticsLogStore diagnosticsLogStore(Ref ref) {
  return DeviceDiagnosticsLogStore();
}
