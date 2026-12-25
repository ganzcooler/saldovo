import 'dart:convert';

import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/import/presentation/import_history_screen.dart';
import 'package:saldovo/features/import/presentation/import_wizard_screen.dart';

import '../../test/helpers/database_fixture.dart';
import '../support/journey_harness.dart';

Finder _dock(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

Future<int> _activeTransactions(JourneyHarness h) async {
  return h.dbOp((AppDatabase db) async {
    final QueryRow row = await db
        .customSelect(
          'SELECT COUNT(*) AS c FROM transactions '
          "WHERE deleted_at IS NULL AND type IN ('expense','income')",
        )
        .getSingle();
    return row.read<int>('c');
  });
}

Future<void> _advanceToReview(
  JourneyHarness h, {
  bool expectTemplate = false,
}) async {
  final Finder next = find.byKey(const ValueKey<String>('import-next-button'));
  await h.tap(next);
  await h.waitFor(
    find.byKey(const ValueKey<String>('import-account-option-acc')),
  );
  await h.tap(find.byKey(const ValueKey<String>('import-account-option-acc')));
  await h.tap(next);
  await h.waitFor(
    find.byKey(const ValueKey<String>('import-interpreted-preview-table')),
  );
  if (expectTemplate) {
    await h.waitFor(
      find.byKey(const ValueKey<String>('import-template-notice')),
    );
  }
  await h.tap(next);
  await h.waitFor(find.byKey(const ValueKey<String>('import-review-row-0')));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 9: CSV preview imports, reuses the saved template, skips '
    'duplicates and undoes the second batch',
    (WidgetTester tester) async {
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        seed: (AppDatabase db) async {
          final DbFixture fx = DbFixture(db);
          await fx.addAccount(id: 'acc', name: 'Girokonto');
          await fx.addCategory(id: 'food', name: 'Lebensmittel');
        },
      );

      await h.tap(_dock('Mehr'));
      await h.tap(find.text('CSV-Import'));
      await h.waitFor(find.byType(ImportHistoryScreen));
      expect(find.text('Noch keine Importe'), findsOneWidget);

      const String firstCsv =
          'Datum;Betrag;Bezeichnung;Empfänger;Notiz\n'
          '01.12.2026;-4,50;Kaffee;REWE;Kaffee\n'
          '02.12.2026;10,00;Gehalt;Arbeitgeber;Dezember\n';
      h.queuePickedFile(name: 'umsatz.csv', bytes: utf8.encode(firstCsv));
      await h.tap(find.byKey(const ValueKey<String>('import-select-file')));
      await h.waitFor(find.byType(ImportWizardScreen));
      await h.waitFor(
        find.byKey(const ValueKey<String>('import-raw-preview-table')),
      );
      expect(find.textContaining('5 Spalten'), findsOneWidget);

      await _advanceToReview(h);
      await h.tap(find.byKey(const ValueKey<String>('import-import-button')));
      await h.waitFor(find.text('Import abgeschlossen'));
      expect(await _activeTransactions(h), 2);
      final QueryRow templates1 = await h.dbOp(
        (AppDatabase db) => db
            .customSelect('SELECT COUNT(*) AS c FROM import_mapping_templates')
            .getSingle(),
      );
      expect(templates1.read<int>('c'), 1);

      await h.tap(find.byKey(const ValueKey<String>('import-result-finish')));
      await h.waitFor(find.byType(ImportHistoryScreen));

      // Second file overlaps the first two rows and adds one new row.
      const String secondCsv =
          'Datum;Betrag;Bezeichnung;Empfänger;Notiz\n'
          '01.12.2026;-4,50;Kaffee;REWE;Kaffee\n'
          '02.12.2026;10,00;Gehalt;Arbeitgeber;Dezember\n'
          '03.12.2026;-2,00;Brot;Bäcker;Frühstück\n';
      h.queuePickedFile(name: 'umsatz2.csv', bytes: utf8.encode(secondCsv));
      await h.tap(find.byKey(const ValueKey<String>('import-select-file')));
      await h.waitFor(find.byType(ImportWizardScreen));
      await h.waitFor(
        find.byKey(const ValueKey<String>('import-raw-preview-table')),
      );
      await _advanceToReview(h, expectTemplate: true);
      expect(find.text('1 Buchung importieren'), findsOneWidget);

      await h.tap(find.byKey(const ValueKey<String>('import-import-button')));
      await h.waitFor(find.text('Import abgeschlossen'));
      expect(await _activeTransactions(h), 3);

      await h.tap(find.byKey(const ValueKey<String>('import-result-undo')));
      await h.tap(
        find.byKey(const ValueKey<String>('import-result-undo-confirm')),
      );
      await h.waitFor(find.text('Import rückgängig gemacht'));
      expect(await _activeTransactions(h), 2);
      final List<QueryRow> batches = await h.dbOp(
        (AppDatabase db) => db
            .customSelect(
              'SELECT status FROM import_batches ORDER BY imported_at, id',
            )
            .get(),
      );
      expect(
        batches.map((QueryRow row) => row.read<String>('status')).toSet(),
        <String>{'committed', 'undone'},
      );
    },
  );
}
