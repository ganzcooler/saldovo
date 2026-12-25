import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/recurring/presentation/recurring_catchup_controller.dart';
import 'package:saldovo/features/recurring/presentation/recurring_form_screen.dart';
import 'package:saldovo/features/recurring/presentation/recurring_rules_screen.dart';
import 'package:saldovo/features/settings/presentation/more_screen.dart';

import '../../test/helpers/database_fixture.dart';
import '../support/journey_harness.dart';

Finder _dock(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

Future<List<String>> _occurrences(JourneyHarness h) async {
  final List<QueryRow> rows = await h.dbOp(
    (AppDatabase db) => db
        .customSelect(
          'SELECT occurrence_date FROM transactions '
          'WHERE recurring_rule_id IS NOT NULL '
          'ORDER BY occurrence_date',
        )
        .get(),
  );
  return rows
      .map((QueryRow row) => row.read<String>('occurrence_date'))
      .toList();
}

Future<RecurringRuleRow> _rule(JourneyHarness h) {
  return h.dbOp((AppDatabase db) => db.select(db.recurringRules).getSingle());
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 11 (smoke): recurring rule catches up on clock advance/resume '
    'without duplicates, then skip and pause behave correctly',
    (WidgetTester tester) async {
      final JourneyClock clock = JourneyClock(DateTime(2026, 1, 24, 12));
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        overrides: <Override>[
          recurringCatchUpClockProvider.overrideWithValue(() => clock.now),
        ],
        seed: (AppDatabase db) async {
          final DbFixture fx = DbFixture(db);
          await fx.addAccount(id: 'a', name: 'Girokonto');
          await fx.addCategory(id: 'c', name: 'Wohnen');
        },
      );

      await h.tap(_dock('Mehr'));
      await h.waitFor(find.byType(MoreScreen));
      await h.tap(find.text('Wiederkehrende Buchungen'));
      await h.waitFor(find.byType(RecurringRulesScreen));
      await h.waitFor(find.text('Noch keine wiederkehrenden Buchungen'));

      await h.tap(
        find.byKey(const ValueKey<String>('recurring-create-button')),
      );
      await h.waitFor(find.byType(RecurringFormScreen));
      await h.enterText(
        find.byKey(const ValueKey<String>('recurring-amount-field')),
        '25,00',
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('recurring-title-field')),
        'Miete',
      );
      await h.tap(find.byKey(const ValueKey<String>('recurring-save-button')));
      await h.waitForGone(
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );
      RecurringRuleRow rule = await _rule(h);
      await h.waitFor(find.byKey(ValueKey<String>('recurring-row-${rule.id}')));
      expect(await _occurrences(h), <String>['2026-01-24']);

      // Advance three months and resume: catches up February and March.
      clock.now = DateTime(2026, 3, 24, 12);
      await h.lifecycle(AppLifecycleState.paused);
      await h.lifecycle(AppLifecycleState.resumed);
      await h.waitFor(find.text('Nächste: 24. Apr 2026'));
      expect(await _occurrences(h), <String>[
        '2026-01-24',
        '2026-02-24',
        '2026-03-24',
      ]);
      rule = await _rule(h);
      expect(rule.nextDueDate, '2026-04-24');
      expect(rule.lastHandledDate, '2026-03-24');

      // Another resume without clock progress stays duplicate-free.
      await h.lifecycle(AppLifecycleState.paused);
      await h.lifecycle(AppLifecycleState.resumed);
      expect(await _occurrences(h), hasLength(3));

      // Skip the next occurrence (24 April) without creating a booking.
      await h.tap(
        find.byKey(ValueKey<String>('recurring-overflow-${rule.id}')),
      );
      await h.tap(find.byKey(ValueKey<String>('recurring-skip-${rule.id}')));
      await h.waitFor(find.text('Nächstes Vorkommen überspringen?'));
      await h.tap(find.byKey(const ValueKey<String>('recurring-skip-confirm')));
      await h.waitForGone(find.text('Nächstes Vorkommen überspringen?'));
      rule = await _rule(h);
      expect(rule.nextDueDate, '2026-05-24');
      expect(rule.lastHandledDate, '2026-04-24');
      expect(await _occurrences(h), hasLength(3));

      // Pause stops generation and does not backfill paused months.
      await h.tap(
        find.byKey(ValueKey<String>('recurring-overflow-${rule.id}')),
      );
      await h.tap(find.byKey(ValueKey<String>('recurring-pause-${rule.id}')));
      await h.waitFor(find.text('Pausiert'));
      rule = await _rule(h);
      expect(rule.paused, isTrue);
      clock.now = DateTime(2026, 6, 24, 12);
      await h.lifecycle(AppLifecycleState.paused);
      await h.lifecycle(AppLifecycleState.resumed);
      expect(await _occurrences(h), hasLength(3));
      rule = await _rule(h);
      expect(rule.nextDueDate, '2026-05-24');
    },
  );
}
