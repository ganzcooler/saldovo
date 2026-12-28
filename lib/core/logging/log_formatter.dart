import 'package:logging/logging.dart';

/// Formats a [LogRecord] without ever calling `toString()` on the error.
///
/// Only the technical error type is written, never the error message, so
/// financial data accidentally carried in an exception message cannot reach
/// log files or the console.
String formatLogRecord(LogRecord record) {
  final StringBuffer buffer = StringBuffer()
    ..write(record.time.toUtc().toIso8601String())
    ..write(' [')
    ..write(record.level.name)
    ..write('] ')
    ..write(record.loggerName)
    ..write(' ')
    ..write(record.message);

  if (record.error != null) {
    buffer
      ..write(' error=')
      ..write(technicalErrorType(record.error));
  }
  if (record.stackTrace != null) {
    buffer
      ..write('\n')
      ..write(record.stackTrace);
  }
  return buffer.toString();
}

/// Technical type name of [error] without calling `toString()` on it.
///
/// Used for diagnostics and exports so exception messages (which could carry
/// financial data) are never retained or written.
String? technicalErrorType(Object? error) {
  return error?.runtimeType.toString();
}
