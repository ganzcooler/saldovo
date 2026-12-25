import 'dart:async';

import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/diagnostics/diagnostics_exporter.dart';
import 'package:saldovo/features/data_reset/data/data_reset_service.dart';

class FakeDiagnosticsExporter implements DiagnosticsExporter {
  int calls = 0;
  String? lastErrorType;

  @override
  Future<String> export({String? lastErrorType}) async {
    calls++;
    this.lastErrorType = lastErrorType;
    return '/tmp/diagnostics.txt';
  }
}

/// Configurable Data Reset runner for widget and bootstrap tests.
class FakeDataResetRunner implements DataResetRunner {
  int calls = 0;
  Completer<void>? gate;
  int? gateOnCall;
  final List<Object> errors = <Object>[];
  Future<AppDatabase> Function(int call)? onReset;

  @override
  Future<AppDatabase> reset() async {
    calls++;
    final int call = calls;
    final Completer<void>? wait = gate;
    if (wait != null && (gateOnCall == null || gateOnCall == call)) {
      await wait.future;
    }
    if (errors.isNotEmpty) {
      throw errors.removeAt(0);
    }
    final Future<AppDatabase> Function(int call)? create = onReset;
    if (create == null) {
      throw StateError('FakeDataResetRunner has no onReset configured');
    }
    return create(call);
  }
}
