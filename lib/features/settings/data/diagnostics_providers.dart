import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/diagnostics/diagnostics_log_store.dart';
import '../domain/diagnostics_counts.dart';
import 'drift_diagnostics_counts_reader.dart';

part 'diagnostics_providers.g.dart';

@Riverpod(keepAlive: true)
DiagnosticsCountsReader diagnosticsCountsReader(Ref ref) {
  return DriftDiagnosticsCountsReader(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
Future<DiagnosticsCounts> diagnosticsCounts(Ref ref) {
  return ref.watch(diagnosticsCountsReaderProvider).read();
}

@Riverpod(keepAlive: true)
int diagnosticsSchemaVersion(Ref ref) => AppDatabase.currentSchemaVersion;

@Riverpod(keepAlive: true)
Future<DiagnosticsLogSummary> diagnosticsLogs(Ref ref) {
  return ref.watch(diagnosticsLogStoreProvider).read();
}
