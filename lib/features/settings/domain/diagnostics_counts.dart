import 'package:freezed_annotation/freezed_annotation.dart';

part 'diagnostics_counts.freezed.dart';

/// Counts of local logical entities shown on the diagnostics screen.
///
/// Only row counts are exposed; no financial values or titles leave the data
/// layer here.
@freezed
abstract class DiagnosticsCounts with _$DiagnosticsCounts {
  const factory DiagnosticsCounts({
    required int accounts,
    required int categories,
    required int transactions,
    required int budgets,
    required int recurringRules,
    required int importBatches,
  }) = _DiagnosticsCounts;
}

abstract interface class DiagnosticsCountsReader {
  Future<DiagnosticsCounts> read();
}
