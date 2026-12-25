/// Counts of local logical entities shown on the diagnostics screen.
///
/// Only row counts are exposed; no financial values or titles leave the data
/// layer here.
class DiagnosticsCounts {
  const DiagnosticsCounts({
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.recurringRules,
    required this.importBatches,
  });

  final int accounts;
  final int categories;
  final int transactions;
  final int budgets;
  final int recurringRules;
  final int importBatches;
}

abstract interface class DiagnosticsCountsReader {
  Future<DiagnosticsCounts> read();
}
