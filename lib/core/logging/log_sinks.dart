import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

import 'log_formatter.dart';

/// Destination for formatted log records.
abstract interface class LogSink {
  void write(LogRecord record);
}

/// Writes formatted log records to the console (debug/profile).
class ConsoleLogSink implements LogSink {
  ConsoleLogSink({void Function(String line)? writer})
    : _writer = writer ?? debugPrint;

  final void Function(String line) _writer;

  @override
  void write(LogRecord record) {
    _writer(formatLogRecord(record));
  }
}

/// Rotating local file sink for release warnings and errors.
///
/// Four files of at most 5 MiB give a total budget of 20 MiB. When the newest
/// file is full, the oldest file is deleted and the others are rotated, so the
/// oldest log data is overwritten. Logs never leave the device on their own.
class RotatingFileLogSink implements LogSink {
  RotatingFileLogSink({
    required this.directory,
    this.maxFileBytes = defaultMaxFileBytes,
    this.maxFiles = defaultMaxFiles,
  }) : assert(maxFileBytes > 0),
       assert(maxFiles > 0);

  static const int defaultMaxFileBytes = 5 * 1024 * 1024;
  static const int defaultMaxFiles = 4;
  static const int totalBudgetBytes = 20 * 1024 * 1024;

  final Directory directory;
  final int maxFileBytes;
  final int maxFiles;

  File _file(int index) =>
      File('${directory.path}${Platform.pathSeparator}saldovo-$index.log');

  /// Currently existing log files, newest first. Visible for diagnostics/tests.
  List<File> get files => <File>[
    for (int i = 0; i < maxFiles; i++)
      if (_file(i).existsSync()) _file(i),
  ];

  @override
  void write(LogRecord record) {
    String line = formatLogRecord(record);
    List<int> bytes = utf8.encode('$line\n');
    if (bytes.length > maxFileBytes) {
      line = _truncateUtf8(line, maxFileBytes - 1);
      bytes = utf8.encode('$line\n');
    }

    directory.createSync(recursive: true);
    final File current = _file(0);
    if (current.existsSync() &&
        current.lengthSync() + bytes.length > maxFileBytes) {
      _rotate();
    }
    current.writeAsBytesSync(bytes, mode: FileMode.append, flush: true);
  }

  void _rotate() {
    final File oldest = _file(maxFiles - 1);
    if (oldest.existsSync()) {
      oldest.deleteSync();
    }
    for (int i = maxFiles - 2; i >= 0; i--) {
      final File source = _file(i);
      if (!source.existsSync()) {
        continue;
      }
      final File target = _file(i + 1);
      if (target.existsSync()) {
        target.deleteSync();
      }
      source.renameSync(target.path);
    }
  }

  String _truncateUtf8(String value, int maxBytes) {
    final StringBuffer buffer = StringBuffer();
    int used = 0;
    for (final int rune in value.runes) {
      final String char = String.fromCharCode(rune);
      final int length = utf8.encode(char).length;
      if (used + length > maxBytes) {
        break;
      }
      buffer.write(char);
      used += length;
    }
    return buffer.toString();
  }
}
