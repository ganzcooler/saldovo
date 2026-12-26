import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

import '../../test/helpers/database_fixture.dart';
import '../../test/helpers/interaction_helpers.dart';
import '../support/journey_harness.dart';

const ValueKey<String> _listScrollKey = ValueKey<String>(
  'transactions-list-scroll',
);

ScrollController _listController(WidgetTester tester) {
  return tester
      .widget<CustomScrollView>(find.byKey(_listScrollKey))
      .controller!;
}

int _entryCount(WidgetTester tester) {
  final SliverList sliverList = tester.widget<SliverList>(
    find.descendant(
      of: find.byKey(_listScrollKey),
      matching: find.byType(SliverList),
    ),
  );
  return sliverList.delegate.estimatedChildCount!;
}

Future<void> _triggerAutoLoadMore(WidgetTester tester, JourneyHarness h) async {
  final ScrollController controller = _listController(tester);
  controller.jumpTo(controller.position.maxScrollExtent);
  await h.pump(cycles: 2);
}

Future<void> _waitForEntryCount(
  WidgetTester tester,
  JourneyHarness h,
  int expected, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final Stopwatch watch = Stopwatch()..start();
  while (watch.elapsed <= timeout) {
    if (_entryCount(tester) == expected) {
      return;
    }
    await h.pump(cycles: 1);
  }
  throw TestFailure(
    'Timed out waiting for $expected list entries, got ${_entryCount(tester)}',
  );
}

Future<void> _scrollToFooter(WidgetTester tester, JourneyHarness h) async {
  final Finder footer = find.byKey(
    const ValueKey<String>('transactions-footer'),
  );
  final ScrollController controller = _listController(tester);
  for (int i = 0; i < 20; i++) {
    controller.jumpTo(controller.position.maxScrollExtent);
    await h.pump(cycles: 1);
    if (footer.evaluate().isNotEmpty) {
      return;
    }
  }
  throw TestFailure('Timed out scrolling to the transaction list footer');
}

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

      await h.tap(dockTab('Buchungen'));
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

      // First page holds 50 rows (72 list entries with month/day headers and
      // footer); scrolling near the end auto-loads the next 50 rows per page.
      expect(_entryCount(tester), 72);

      await _triggerAutoLoadMore(tester, h);
      await _waitForEntryCount(tester, h, 140);
      await _triggerAutoLoadMore(tester, h);
      await _waitForEntryCount(tester, h, 184);
      await _scrollToFooter(tester, h);
      expect(find.textContaining('Alle 132 Buchungen geladen'), findsOneWidget);

      // FTS5 search with debounce.
      await h.enterText(
        find.byKey(const ValueKey<String>('transactions-search-field')),
        'Kaffee',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await h.pump();
      await h.waitFor(
        find.byKey(const ValueKey<String>('transaction-row-tx-095')),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx-095')),
        findsOneWidget,
      );
      expect(_entryCount(tester), 76);
      await _scrollToFooter(tester, h);
      expect(find.textContaining('Alle 26 Buchungen geladen'), findsOneWidget);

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
      await h.waitFor(
        find.byKey(const ValueKey<String>('transaction-row-tx-119')),
      );
      expect(
        find.byKey(const ValueKey<String>('transaction-row-tx-119')),
        findsOneWidget,
      );
      expect(_entryCount(tester), 72);
      await _triggerAutoLoadMore(tester, h);
      await _waitForEntryCount(tester, h, 140);
      await _triggerAutoLoadMore(tester, h);
      await _waitForEntryCount(tester, h, 180);
      await _scrollToFooter(tester, h);
      expect(find.textContaining('Alle 130 Buchungen geladen'), findsOneWidget);
    },
  );
}
