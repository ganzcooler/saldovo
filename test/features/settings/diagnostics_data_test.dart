import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/settings/data/drift_diagnostics_counts_reader.dart';
import 'package:saldovo/features/settings/domain/diagnostics_counts.dart';

import '../../helpers/database_fixture.dart';

void main() {
  test(
    'counts all logical data tables without exposing financial values',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final DbFixture fixture = DbFixture(db);
      final account = await fixture.addAccount();
      final category = await fixture.addCategory();
      await fixture.addTransaction(
        accountId: account.id,
        categoryId: category.id,
        title: 'Geheime Buchung 123,45 €',
      );
      await fixture.addBudget(
        categoryId: category.id,
        effectiveMonth: '2026-12',
      );
      await fixture.addRecurringRule(
        accountId: account.id,
        categoryId: category.id,
        startDate: '2026-12-01',
        nextDueDate: '2026-12-01',
      );
      await fixture.addImportBatch(accountId: account.id);

      final DiagnosticsCounts counts = await DriftDiagnosticsCountsReader(db)
          .read();

      expect(counts.accounts, 1);
      expect(counts.categories, 1);
      expect(counts.transactions, 1);
      expect(counts.budgets, 1);
      expect(counts.recurringRules, 1);
      expect(counts.importBatches, 1);
    },
  );
}
