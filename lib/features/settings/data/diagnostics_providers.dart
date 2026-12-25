import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/diagnostics/diagnostics_log_store.dart';
import '../domain/diagnostics_counts.dart';
import 'drift_diagnostics_counts_reader.dart';

part 'diagnostics_providers.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

@Riverpod(keepAlive: true)
DiagnosticsCountsReader diagnosticsCountsReader(Ref ref) {
  return DriftDiagnosticsCountsReader(ref.watch(appDatabaseProvider));
}

/// Auto-disposed so reopening Diagnose after data mutations reloads fresh
/// counts instead of showing the previous session's snapshot.
@Riverpod(retry: _noRetry)
Future<DiagnosticsCounts> diagnosticsCounts(Ref ref) {
  return ref.watch(diagnosticsCountsReaderProvider).read();
}

@Riverpod(keepAlive: true)
int diagnosticsSchemaVersion(Ref ref) => AppDatabase.currentSchemaVersion;

/// Auto-disposed so reopening Diagnose after logging activity (or deleting
/// logs) reads the current files instead of a cached snapshot.
@Riverpod(retry: _noRetry)
Future<DiagnosticsLogSummary> diagnosticsLogs(Ref ref) {
  return ref.watch(diagnosticsLogStoreProvider).read();
}
