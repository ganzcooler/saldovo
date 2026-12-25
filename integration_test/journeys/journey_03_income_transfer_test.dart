import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';

import '../../test/helpers/database_fixture.dart';
import '../support/journey_harness.dart';

Finder _dock(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

Future<List<QueryRow>> _transactions(JourneyHarness h) {
  return h.dbOp(
    (AppDatabase db) => db
        .customSelect(
          'SELECT type, amount_cents, account_id, target_account_id, title '
          'FROM transactions ORDER BY row_id',
        )
        .get(),
  );
}

Future<void> _choose(JourneyHarness h, String rowKey, String optionKey) async {
  await h.tap(find.byKey(ValueKey<String>(rowKey)));
  await h.tap(find.byKey(ValueKey<String>(optionKey)));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 3: income switches start to cashflow and transfers move money '
    'between asset and liability without changing net worth',
    (WidgetTester tester) async {
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        seed: (AppDatabase db) async {
          final DbFixture fx = DbFixture(db);
          await fx.addAccount(
            id: 'asset',
            name: 'Girokonto',
            type: AccountType.asset,
            sortOrder: 0,
          );
          await fx.addAccount(
            id: 'liab',
            name: 'Kreditkarte',
            type: AccountType.liability,
            sortOrder: 0,
          );
          await fx.addCategory(id: 'salary', name: 'Gehalt');
          await fx.addCategory(id: 'food', name: 'Lebensmittel');
          await fx.addTransaction(
            id: 'open-asset',
            type: TransactionType.adjustment,
            accountId: 'asset',
            amountCents: 100000,
            occurredAt: '2026-01-01T00:00',
            title: 'Anfangsbestand',
          );
          await fx.addTransaction(
            id: 'open-liab',
            type: TransactionType.adjustment,
            accountId: 'liab',
            amountCents: -20000,
            occurredAt: '2026-01-01T00:00',
            title: 'Anfangsbestand',
          );
        },
      );
      expect(find.byType(StartScreen), findsOneWidget);
      await h.waitFor(find.text('Girokonto'));
      expect(find.text('Ausgaben'), findsWidgets);

      // Income.
      await h.tap(_dock('Buchung erfassen'));
      await h.waitFor(find.byType(CaptureScreen));
      await h.tap(find.text('Einnahme'));
      await h.enterText(
        find.byKey(const ValueKey<String>('capture-amount-field')),
        '2.500,00',
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('capture-title-field')),
        'Gehalt',
      );
      await h.tap(find.byKey(const ValueKey<String>('capture-save')));
      await h.waitForGone(find.byType(CaptureScreen));
      await h.waitFor(find.text('Cashflow'));

      List<QueryRow> rows = await _transactions(h);
      final QueryRow income = rows.lastWhere(
        (QueryRow row) => row.read<String>('title') == 'Gehalt',
      );
      expect(income.read<String>('type'), 'income');
      expect(income.read<int>('amount_cents'), 250000);
      expect(income.read<String>('account_id'), 'asset');

      // Transfer asset -> liability.
      await h.tap(_dock('Buchung erfassen'));
      await h.waitFor(find.byType(CaptureScreen));
      await h.tap(find.text('Umbuchung'));
      await h.enterText(
        find.byKey(const ValueKey<String>('capture-amount-field')),
        '100,00',
      );
      await _choose(h, 'capture-source-row', 'capture-account-asset');
      await _choose(h, 'capture-target-row', 'capture-account-liab');
      await h.tap(find.byKey(const ValueKey<String>('capture-save')));
      await h.waitForGone(find.byType(CaptureScreen));

      // Transfer liability -> asset.
      await h.tap(_dock('Buchung erfassen'));
      await h.waitFor(find.byType(CaptureScreen));
      await h.tap(find.text('Umbuchung'));
      await h.enterText(
        find.byKey(const ValueKey<String>('capture-amount-field')),
        '50,00',
      );
      await _choose(h, 'capture-source-row', 'capture-account-liab');
      await _choose(h, 'capture-target-row', 'capture-account-asset');
      await h.tap(find.byKey(const ValueKey<String>('capture-save')));
      await h.waitForGone(find.byType(CaptureScreen));

      rows = await _transactions(h);
      final List<QueryRow> transfers = rows
          .where((QueryRow row) => row.read<String>('type') == 'transfer')
          .toList();
      expect(transfers, hasLength(2));
      expect(transfers[0].read<String>('account_id'), 'asset');
      expect(transfers[0].read<String>('target_account_id'), 'liab');
      expect(transfers[0].read<int>('amount_cents'), 10000);
      expect(transfers[1].read<String>('account_id'), 'liab');
      expect(transfers[1].read<String>('target_account_id'), 'asset');
      expect(transfers[1].read<int>('amount_cents'), 5000);

      final QueryRow netWorth = await h.dbOp(
        (AppDatabase db) => db
            .customSelect(
              'SELECT COALESCE(SUM(CASE WHEN type = \'expense\' '
              'THEN -amount_cents WHEN type = \'transfer\' THEN 0 '
              'ELSE amount_cents END), 0) AS cents FROM transactions '
              'WHERE deleted_at IS NULL',
            )
            .getSingle(),
      );
      expect(netWorth.read<int>('cents'), 330000);

      await h.tap(_dock('Buchungen'));
      await h.waitFor(find.textContaining('Girokonto → Kreditkarte'));
      expect(find.textContaining('Kreditkarte → Girokonto'), findsWidgets);
    },
  );
}
