import 'dart:async';

import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../logging/log_formatter.dart';

part 'diagnostics_last_error.g.dart';

/// Source of log records feeding the reactive diagnostics last-error state.
typedef LogRecordSource = Stream<LogRecord> Function();

/// Default source: all records emitted by the logging package in-process.
@Riverpod(keepAlive: true)
LogRecordSource logRecordSource(Ref ref) {
  return () => Logger.root.onRecord;
}

/// Technical error type of the most recent error-level log record.
///
/// Only the type string is kept; exception objects and messages are never
/// retained so financial data cannot leak into diagnostics. The state is
/// reactive and lives in Riverpod, so `ProviderScope` overrides can inject a
/// custom [LogRecordSource] in tests.
@Riverpod(keepAlive: true)
class DiagnosticsLastError extends _$DiagnosticsLastError {
  StreamSubscription<LogRecord>? _subscription;

  @override
  String? build() {
    unawaited(_subscription?.cancel());
    final Stream<LogRecord> records = ref.watch(logRecordSourceProvider)();
    final StreamSubscription<LogRecord> subscription = records.listen(
      _onRecord,
    );
    _subscription = subscription;
    ref.onDispose(() {
      unawaited(subscription.cancel());
    });
    return null;
  }

  void _onRecord(LogRecord record) {
    if (record.level < Level.SEVERE || record.error == null) {
      return;
    }
    state = technicalErrorType(record.error);
  }

  /// Clears the remembered error after diagnostic logs were deleted.
  void clear() {
    state = null;
  }
}
