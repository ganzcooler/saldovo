import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/budgets/presentation/budgets_screen.dart';
import 'package:saldovo/features/settings/presentation/more_screen.dart';

import '../../test/helpers/database_fixture.dart';
import '../support/journey_harness.dart';

Finder _dock(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

Finder _rowText(String categoryId, String text) => find.descendant(
  of: find.byKey(ValueKey<String>('budget-row-$categoryId')),
  matching: find.text(text),
);

Future<List<QueryRow>> _versions(JourneyHarness h) {
  return h.dbOp(
    (AppDatabase db) => db
        .customSelect(
          'SELECT effective_month, amount_cents, deleted_at FROM budgets '
          "WHERE category_id = 'food' ORDER BY effective_month",
        )
        .get(),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 6: create budget, see consumption, keep history across month '
    'change, change current amount and delete all versions',
    (WidgetTester tester) async {
      final JourneyClock clock = JourneyClock(DateTime(2026, 12, 15, 12));
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        overrides: <Override>[
          budgetsClockProvider.overrideWithValue(() => clock.now),
        ],
        seed: (AppDatabase db) async {
          final DbFixture fx = DbFixture(db);
          await fx.addAccount(id: 'acc', name: 'Girokonto');
          await fx.addCategory(id: 'food', name: 'Lebensmittel');
          await fx.addTransaction(
            id: 'dec-expense',
            accountId: 'acc',
            categoryId: 'food',
            amountCents: 3000,
            occurredAt: '2026-12-10T10:00',
            title: 'Wocheneinkauf',
          );
        },
      );

      await h.tap(_dock('Mehr'));
      await h.waitFor(find.byType(MoreScreen));
      await h.tap(find.text('Budgets'));
      await h.waitFor(find.byType(BudgetsScreen));

      await h.tap(find.byKey(const ValueKey<String>('budgets-add-button')));
      await h.tap(
        find.byKey(const ValueKey<String>('budget-add-category-food')),
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('budget-amount-field')),
        '100,00',
      );
      await h.tap(find.byKey(const ValueKey<String>('budget-save-button')));
      await h.waitFor(find.byKey(const ValueKey<String>('budget-row-food')));
      expect(_rowText('food', AppFormats.currencyCents(3000)), findsOneWidget);
      expect(_rowText('food', AppFormats.currencyCents(7000)), findsOneWidget);

      // Edit the running month version.
      await h.tap(find.byKey(const ValueKey<String>('budget-row-food')));
      await h.enterText(
        find.byKey(const ValueKey<String>('budget-amount-field')),
        '150,00',
      );
      await h.tap(find.byKey(const ValueKey<String>('budget-save-button')));
      await h.waitForGone(
        find.byKey(const ValueKey<String>('budget-save-button')),
      );
      List<QueryRow> versions = await _versions(h);
      expect(versions, hasLength(1));
      expect(versions.single.read<String>('effective_month'), '2026-12');
      expect(versions.single.read<int>('amount_cents'), 15000);

      // Next month: the standing budget carries over, consumption resets.
      clock.now = DateTime(2027, 1, 15, 12);
      await h.tap(find.byTooltip('Zurück'));
      await h.waitFor(find.byType(MoreScreen));
      await h.tap(find.text('Budgets'));
      await h.waitFor(find.byKey(const ValueKey<String>('budget-row-food')));
      expect(_rowText('food', AppFormats.currencyCents(15000)), findsWidgets);
      expect(_rowText('food', AppFormats.currencyCents(0)), findsOneWidget);

      // A January booking consumes only the new month.
      await h.dbOp((AppDatabase db) {
        return DbFixture(db).addTransaction(
          id: 'jan-expense',
          accountId: 'acc',
          categoryId: 'food',
          amountCents: 4000,
          occurredAt: '2027-01-05T10:00',
          title: 'Januar',
        );
      });
      h.refreshLedger();
      await h.waitFor(
        find.descendant(
          of: find.byKey(const ValueKey<String>('budget-row-food')),
          matching: find.text(AppFormats.currencyCents(4000)),
        ),
      );

      // Changing the amount in January appends a version; December stays 150.
      await h.tap(find.byKey(const ValueKey<String>('budget-row-food')));
      await h.enterText(
        find.byKey(const ValueKey<String>('budget-amount-field')),
        '200,00',
      );
      await h.tap(find.byKey(const ValueKey<String>('budget-save-button')));
      await h.waitForGone(
        find.byKey(const ValueKey<String>('budget-save-button')),
      );
      versions = await _versions(h);
      expect(versions, hasLength(2));
      expect(versions[0].read<String>('effective_month'), '2026-12');
      expect(versions[0].read<int>('amount_cents'), 15000);
      expect(versions[1].read<String>('effective_month'), '2027-01');
      expect(versions[1].read<int>('amount_cents'), 20000);

      // Delete removes every version from the management screen.
      await h.tap(find.byKey(const ValueKey<String>('budget-overflow-food')));
      await h.tap(find.byKey(const ValueKey<String>('budget-delete-food')));
      await h.waitForGone(
        find.byKey(const ValueKey<String>('budget-row-food')),
      );
      versions = await _versions(h);
      expect(versions, hasLength(2));
      expect(
        versions.every(
          (QueryRow row) => row.readNullable<String>('deleted_at') != null,
        ),
        isTrue,
      );
    },
  );
}
