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
      ..write(record.error.runtimeType);
  }
  if (record.stackTrace != null) {
    buffer
      ..write('\n')
      ..write(record.stackTrace);
  }
  return buffer.toString();
}
