import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../test/helpers/database_fixture.dart';
import '../support/journey_harness.dart';

Finder _dock(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 7: list groups by month/day, paginates 50 at a time, supports '
    'FTS search, filters, and running balances',
    (WidgetTester tester) async {
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        seed: (AppDatabase db) async {
          final DbFixture fx = DbFixture(db);
          await fx.addAccount(id: 'a', name: 'Girokonto', sortOrder: 0);
          await fx.addAccount(id: 'b', name: 'Sparkonto', sortOrder: 1);
          await fx.addCategory(id: 'food', name: 'Lebensmittel');
          await fx.addTransaction(
            id: 'open-a',
            type: TransactionType.adjustment,
            accountId: 'a',
            amountCents: 100000,
            occurredAt: '2026-01-01T00:00',
            title: 'Anfangsbestand',
          );
          await fx.addTransaction(
            id: 'open-b',
            type: TransactionType.adjustment,
            accountId: 'b',
            amountCents: 50000,
            occurredAt: '2026-01-01T00:00',
            title: 'Anfangsbestand',
          );
          for (int i = 0; i < 130; i++) {
            final String day = ((i % 24) + 1).toString().padLeft(2, '0');
            final String hour = (i % 24).toString().padLeft(2, '0');
            final String minute = (i % 60).toString().padLeft(2, '0');
            await fx.addTransaction(
              id: 'tx-${i.toString().padLeft(3, '0')}',
              accountId: 'a',
              categoryId: 'food',
              amountCents: 100 + i,
              occurredAt: '2026-12-${day}T$hour:$minute',
              title: i % 5 == 0 ? 'Kaffee $i' : 'Einkauf $i',
            );
          }
        },
      );

      await h.tap(_dock('Buchungen'));
      await h.waitFor(
        find.byKey(const ValueKey<String>('transaction-row-tx-119')),
      );

      // Grouping headers and running balances are visible.
      expect(
        find.byKey(const ValueKey<String>('transaction-month-2026-12')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-day-2026-12-24')),
        findsOneWidget,
      );
      expect(find.textContaining('Kontostand'), findsWidgets);

      // First page is 50 rows with footer and a load-more button.
      expect(find.textContaining('50 geladen'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('transactions-load-more-button')),
        findsOneWidget,
      );

      await h.tap(
        find.byKey(const ValueKey<String>('transactions-load-more-button')),
      );
      await h.waitFor(find.textContaining('100 geladen'));
      await h.tap(
        find.byKey(const ValueKey<String>('transactions-load-more-button')),
      );
      await h.waitFor(find.text('Alle 132 Buchungen geladen'));

      // FTS5 search with debounce.
      await h.enterText(
        find.byKey(const ValueKey<String>('transactions-search-field')),
        'Kaffee',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await h.pump();
      await h.waitFor(find.text('Alle 26 Buchungen geladen'));
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx-095')),
        findsOneWidget,
      );

      // Clear search and combine filter dimensions via the filter sheet.
      await h.tap(
        find.byKey(const ValueKey<String>('transactions-search-clear')),
      );
      await h.tap(
        find.byKey(const ValueKey<String>('transactions-filter-button')),
      );
      await h.tap(
        find.byKey(const ValueKey<String>('transactions-filter-account-a')),
      );
      await h.tap(
        find.byKey(const ValueKey<String>('transactions-filter-done')),
      );
      await h.waitFor(
        find.byKey(const ValueKey<String>('transactions-filter-chip-account')),
      );

      await h.tap(
        find.byKey(const ValueKey<String>('transactions-filter-button')),
      );
      await h.tap(
        find.byKey(const ValueKey<String>('transactions-filter-type-expense')),
      );
      await h.tap(
        find.byKey(const ValueKey<String>('transactions-filter-done')),
      );
      await h.waitFor(
        find.byKey(const ValueKey<String>('transactions-filter-chip-type')),
      );
      await h.waitFor(find.text('Alle 130 Buchungen geladen'));
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx-119')),
        findsOneWidget,
      );
    },
  );
}
