import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/time/wall_clock.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';

import '../../test/helpers/database_fixture.dart';
import '../support/journey_harness.dart';

Finder _dock(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

Future<int> _activeExpenseCount(JourneyHarness h) async {
  return h.dbOp((AppDatabase db) async {
    final QueryRow row = await db
        .customSelect(
          "SELECT COUNT(*) AS c FROM transactions "
          "WHERE deleted_at IS NULL AND type = 'expense'",
        )
        .getSingle();
    return row.read<int>('c');
  });
}

Future<void> _captureExpense(
  JourneyHarness h, {
  required String amount,
  required String title,
}) async {
  await h.tap(_dock('Buchung erfassen'));
  await h.waitFor(find.byType(CaptureScreen));
  await h.enterText(
    find.byKey(const ValueKey<String>('capture-amount-field')),
    amount,
  );
  await h.enterText(
    find.byKey(const ValueKey<String>('capture-title-field')),
    title,
  );
  await h.tap(find.byKey(const ValueKey<String>('capture-save')));
  await h.waitForGone(find.byType(CaptureScreen));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 2 (smoke): amount-first expense, undo, then appears on start and '
    'in the transaction list',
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
        },
      );

      expect(find.byType(StartScreen), findsOneWidget);
      await h.waitFor(find.text('Girokonto'));

      // Amount-first capture with undo.
      await _captureExpense(h, amount: '12,34', title: 'Kaffee');
      expect(find.text('Rückgängig'), findsOneWidget);
      await h.waitFor(find.text('Kaffee'));
      expect(await _activeExpenseCount(h), 1);

      await h.tap(find.text('Rückgängig'));
      await h.waitForGone(find.text('Kaffee'));
      expect(await _activeExpenseCount(h), 0);

      // Save again without undo and verify the start page reflects it.
      await _captureExpense(h, amount: '7,50', title: 'Mittag');
      await h.waitFor(find.text('Mittag'));
      expect(await _activeExpenseCount(h), 1);

      // And the transaction list shows the expense, its category and balance.
      await h.tap(_dock('Buchungen'));
      await h.waitFor(find.text('Mittag'));
      expect(find.text('Lebensmittel'), findsWidgets);
      expect(
        find.byKey(
          ValueKey<String>(
            'transaction-day-${WallClock.formatDate(DateTime.now())}',
          ),
        ),
        findsWidgets,
      );
      expect(await _activeExpenseCount(h), 1);
    },
  );
}
