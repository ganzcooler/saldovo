import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../errors/app_failure.dart';
import '../errors/storage_guard.dart';
import '../storage/app_storage_paths.dart';
import '../storage/device_directories.dart';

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

  /// True when no log entries remain; whitespace-only files are empty.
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
    return resolveDeviceDirectory(
      kind: DeviceDirectoryKind.applicationSupport,
      fallbackPrefix: 'saldovo-diagnostics-support-',
    );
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
        if (content.trim().isEmpty) {
          continue;
        }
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
      final Directory backup = Directory(
        '${logsDirectory.path}.rollback-'
        '${DateTime.now().microsecondsSinceEpoch}',
      );
      // Keep a full copy staged before touching the live logs. The 20 MiB
      // log budget keeps this copy feasible and lets a mid-delete failure
      // restore every original file and its content.
      try {
        _copyDirectory(logsDirectory, backup);
      } on FileSystemException {
        _deleteDirectoryQuietly(backup);
        throw const StorageFailure();
      }
      try {
        await _deleteDirectory(logsDirectory);
      } on FileSystemException {
        bool restored = false;
        try {
          _copyDirectory(backup, logsDirectory, overwrite: true);
          restored = true;
        } on FileSystemException {
          // Keep the original storage failure; keep the staged copy for
          // recovery when restoration itself fails.
        }
        if (restored) {
          _deleteDirectoryQuietly(backup);
        }
        throw const StorageFailure();
      }
      _deleteDirectoryQuietly(backup);
    });
  }

  static void _copyDirectory(
    Directory source,
    Directory target, {
    bool overwrite = false,
  }) {
    target.createSync(recursive: true);
    for (final FileSystemEntity entity in source.listSync(followLinks: false)) {
      final String name = p.basename(entity.path);
      final String targetPath = p.join(target.path, name);
      if (entity is Directory) {
        _copyDirectory(entity, Directory(targetPath), overwrite: overwrite);
      } else if (entity is File) {
        final File destination = File(targetPath);
        if (overwrite && destination.existsSync()) {
          destination.deleteSync();
        }
        entity.copySync(targetPath);
      }
    }
  }

  static void _deleteDirectoryQuietly(Directory directory) {
    try {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    } on FileSystemException {
      // Cleanup is best-effort; the live logs were already deleted/restored.
    }
  }
}

@Riverpod(keepAlive: true)
DiagnosticsLogStore diagnosticsLogStore(Ref ref) {
  return DeviceDiagnosticsLogStore();
}
