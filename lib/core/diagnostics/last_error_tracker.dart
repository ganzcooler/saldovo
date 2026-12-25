import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'last_error_tracker.g.dart';

/// Records the most recent technical error without its message, so financial
/// data accidentally carried in an exception message never reaches diagnostics.
abstract final class LastErrorTracker {
  static Object? _lastError;
  static String? _lastErrorType;
  static String? _lastEvent;

  static Object? get lastError => _lastError;

  static String? get lastErrorType => _lastErrorType;

  static String? get lastEvent => _lastEvent;

  static void record(Object? error, {String? event}) {
    _lastError = error;
    _lastErrorType = error?.runtimeType.toString() ?? event;
    _lastEvent = event;
  }

  static void reset() {
    _lastError = null;
    _lastErrorType = null;
    _lastEvent = null;
  }
}

/// Technical last error object for diagnostics; never rendered raw.
@Riverpod(keepAlive: true)
Object? diagnosticsLastError(Ref ref) => LastErrorTracker.lastError;
