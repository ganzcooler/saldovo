import 'package:drift/drift.dart' show QueryRow;

import '../../../core/database/app_database.dart';
import '../../../core/errors/storage_guard.dart';
import '../domain/diagnostics_counts.dart';

/// Reads row counts for the six user-relevant logical tables.
class DriftDiagnosticsCountsReader implements DiagnosticsCountsReader {
  DriftDiagnosticsCountsReader(this._db);

  final AppDatabase _db;

  @override
  Future<DiagnosticsCounts> read() {
    return guardStorage(() async {
      Future<int> count(String table) async {
        final QueryRow row = await _db
            .customSelect('SELECT COUNT(*) AS c FROM $table')
            .getSingle();
        return row.read<int>('c');
      }

      return DiagnosticsCounts(
        accounts: await count('accounts'),
        categories: await count('categories'),
        transactions: await count('transactions'),
        budgets: await count('budgets'),
        recurringRules: await count('recurring_rules'),
        importBatches: await count('import_batches'),
      );
    });
  }
}
