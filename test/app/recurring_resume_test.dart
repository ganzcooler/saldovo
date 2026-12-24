import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/features/recurring/presentation/recurring_catchup_controller.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/data/user_preferences_repository_provider.dart';

import '../helpers/database_fixture.dart';

Future<List<String>> _occurrences(AppDatabase db) async {
  final rows = await db
      .customSelect(
        'SELECT occurrence_date FROM transactions '
        'WHERE recurring_rule_id IS NOT NULL '
        'ORDER BY occurrence_date',
      )
      .get();
  return rows.map((row) => row.read<String>('occurrence_date')).toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'app start and foreground resume catch up with an injected clock without '
    'duplicates',
    (WidgetTester tester) async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final DbFixture fx = DbFixture(db);
      final String accountId = (await fx.addAccount(id: 'a', name: 'Giro')).id;
      final String categoryId = (await fx.addCategory(
        id: 'c',
        name: 'Wohnen',
      )).id;
      await fx.addRecurringRule(
        id: 'r-journey',
        accountId: accountId,
        categoryId: categoryId,
        title: 'Miete',
        amountCents: 2500,
        startDate: '2026-01-24',
        anchorMonth: 1,
        anchorDay: 24,
        nextDueDate: '2026-01-24',
      );
      await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
      DateTime now = DateTime(2026, 1, 24, 12);
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseOpenerProvider.overrideWithValue(() async => db),
            userPreferencesRepositoryProvider.overrideWithValue(
              DriftUserPreferencesRepository(db),
            ),
            recurringCatchUpClockProvider.overrideWithValue(() => now),
          ],
          child: const SaldovoApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Start catch-up uses the injected local date.
      expect(await _occurrences(db), <String>['2026-01-24']);

      // Advancing the clock and resuming catches up missed occurrences.
      now = DateTime(2026, 3, 24, 12);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(await _occurrences(db), <String>[
        '2026-01-24',
        '2026-02-24',
        '2026-03-24',
      ]);

      // A further resume without advancing the clock is duplicate-free.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(await _occurrences(db), <String>[
        '2026-01-24',
        '2026-02-24',
        '2026-03-24',
      ]);
      final RecurringRuleRow rule = (await db
          .select(db.recurringRules)
          .getSingle());
      expect(rule.nextDueDate, '2026-04-24');
      expect(rule.lastHandledDate, '2026-03-24');
    },
  );
}
