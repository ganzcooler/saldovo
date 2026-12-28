import 'package:drift/drift.dart' show QueryRow, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../test/helpers/database_fixture.dart';
import '../../test/helpers/interaction_helpers.dart';
import '../support/journey_harness.dart';

Future<QueryRow> _row(JourneyHarness h, String id) {
  return h.dbOp(
    (AppDatabase db) => db
        .customSelect(
          'SELECT title, amount_cents, deleted_at FROM transactions '
          'WHERE id = ?',
          variables: <Variable<Object>>[Variable<String>(id)],
        )
        .getSingle(),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 4: edit and delete a booking with undo, but adjustments stay '
    'non-deletable and only allow signed amount/date/note edits',
    (WidgetTester tester) async {
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        seed: (AppDatabase db) async {
          final DbFixture fx = DbFixture(db);
          await fx.addAccount(id: 'a1', name: 'Girokonto');
          await fx.addCategory(id: 'c1', name: 'Lebensmittel');
          await fx.addTransaction(
            id: 'opening',
            type: TransactionType.adjustment,
            accountId: 'a1',
            amountCents: 100000,
            occurredAt: '2026-01-01T00:00',
            title: 'Anfangsbestand',
          );
          await fx.addTransaction(
            id: 'expense',
            accountId: 'a1',
            categoryId: 'c1',
            amountCents: 2000,
            occurredAt: '2026-12-10T10:00',
            title: 'Einkauf',
          );
        },
      );

      await h.tap(dockTab('Buchungen'));
      await h.waitFor(
        find.byKey(const ValueKey<String>('transaction-row-expense')),
      );

      // Edit title and amount.
      await h.tap(
        find.byKey(const ValueKey<String>('transaction-row-expense')),
      );
      await h.tap(
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('transaction-edit-title')),
        'Einkauf geändert',
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('transaction-edit-amount')),
        '25,00',
      );
      await h.tap(find.byKey(const ValueKey<String>('transaction-edit-save')));
      await h.waitForGone(
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      await h.waitFor(find.text('Einkauf geändert'));
      QueryRow row = await _row(h, 'expense');
      expect(row.read<String>('title'), 'Einkauf geändert');
      expect(row.read<int>('amount_cents'), 2500);

      // Let the saved snackbar expire so it cannot cover sheet actions below.
      await h.waitForGone(find.byType(SnackBar));

      // Delete with 5 s undo.
      await h.tap(
        find.byKey(const ValueKey<String>('transaction-row-expense')),
      );
      await h.tap(
        find.byKey(const ValueKey<String>('transaction-detail-delete')),
      );
      await h.waitForGone(
        find.byKey(const ValueKey<String>('transaction-row-expense')),
      );
      expect(find.text('Rückgängig'), findsOneWidget);
      row = await _row(h, 'expense');
      expect(row.readNullable<String>('deleted_at'), isNotNull);

      await h.tap(find.text('Rückgängig'));
      await h.waitFor(
        find.byKey(const ValueKey<String>('transaction-row-expense')),
      );
      row = await _row(h, 'expense');
      expect(row.readNullable<String>('deleted_at'), isNull);
      await h.waitForGone(find.byType(SnackBar));

      // Adjustment: no delete action, signed edit remains possible.
      await h.tap(
        find.byKey(const ValueKey<String>('transaction-row-opening')),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-detail-delete')),
        findsNothing,
      );
      expect(find.text('Saldenkorrektur'), findsWidgets);
      await h.tap(
        find.byKey(const ValueKey<String>('transaction-detail-edit')),
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('adjustment-amount-field')),
        '1.234,56',
      );
      await h.tap(find.byKey(const ValueKey<String>('adjustment-save-button')));
      await h.waitForGone(
        find.byKey(const ValueKey<String>('adjustment-save-button')),
      );
      row = await _row(h, 'opening');
      expect(row.read<int>('amount_cents'), 123456);
      expect(row.readNullable<String>('deleted_at'), isNull);
    },
  );
}
