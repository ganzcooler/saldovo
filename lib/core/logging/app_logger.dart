import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../diagnostics/last_error_tracker.dart';
import '../storage/app_storage_paths.dart';
import 'log_sinks.dart';

/// Named logger wrapper. Event names are technical constants; errors are
/// formatted by type only (see [formatLogRecord]).
class AppLogger {
  AppLogger(String name) : _logger = Logger('saldovo.$name');

  final Logger _logger;

  void info(String event) => _logger.info(event);

  void warning(String event, {Object? error, StackTrace? stackTrace}) {
    _logger.warning(event, error, stackTrace);
  }

  void error(String event, {Object? error, StackTrace? stackTrace}) {
    LastErrorTracker.record(error, event: event);
    _logger.severe(event, error, stackTrace);
  }
}

/// Configures process-wide logging.
abstract final class AppLogging {
  static bool _configured = false;
  static final List<StreamSubscription<LogRecord>> _subscriptions =
      <StreamSubscription<LogRecord>>[];

  static bool get isConfigured => _configured;

  static void _clearSinks() {
    for (final StreamSubscription<LogRecord> subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  /// Debug/profile: INFO+ to console. Release: WARNING+ to rotating local files
  /// in the app support directory (20 MiB total budget).
  static Future<void> configureForApp() async {
    if (kReleaseMode) {
      try {
        final Directory support = await getApplicationSupportDirectory();
        configureRelease(
          Directory(p.join(support.path, AppStoragePaths.logsDirectoryName)),
        );
      } on Object catch (error, stackTrace) {
        configureConsole();
        AppLogger(
          'logging',
        ).error('logging.setup_failed', error: error, stackTrace: stackTrace);
      }
    } else {
      configureConsole();
    }
  }

  static void configureConsole({void Function(String line)? writer}) {
    _clearSinks();
    Logger.root.level = Level.INFO;
    final ConsoleLogSink sink = ConsoleLogSink(writer: writer);
    _subscriptions.add(Logger.root.onRecord.listen(sink.write));
    _configured = true;
  }

  static void configureRelease(Directory directory) {
    _clearSinks();
    Logger.root.level = Level.WARNING;
    final RotatingFileLogSink sink = RotatingFileLogSink(directory: directory);
    _subscriptions.add(Logger.root.onRecord.listen(sink.write));
    _configured = true;
  }

  /// Test helper: route records to custom sinks.
  static void configureForTesting({
    required List<LogSink> sinks,
    Level level = Level.ALL,
  }) {
    _clearSinks();
    Logger.root.level = level;
    for (final LogSink sink in sinks) {
      _subscriptions.add(Logger.root.onRecord.listen(sink.write));
    }
    _configured = true;
  }

  static void resetForTesting() {
    _clearSinks();
    Logger.root.level = Level.INFO;
    _configured = false;
  }
}
