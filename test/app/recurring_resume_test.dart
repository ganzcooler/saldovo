import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/l10n/l10n.dart';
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

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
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

  testWidgets(
    'journey: create a rule in the UI, advance the clock and resume without '
    'duplicates',
    (WidgetTester tester) async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final DbFixture fx = DbFixture(db);
      await fx.addAccount(id: 'a', name: 'Giro');
      await fx.addCategory(id: 'c', name: 'Wohnen');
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
      final AppLocalizations l10n = await _l10n();

      await _tap(tester, find.bySemanticsLabel(l10n.tabMore));
      await _tap(tester, find.bySemanticsLabel(l10n.moreRecurring));
      expect(find.text(l10n.recurringEmptyTitle), findsOneWidget);
      await _tap(tester, find.text(l10n.recurringCreate));
      await tester.enterText(
        find.byKey(const ValueKey<String>('recurring-amount-field')),
        '25,00',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('recurring-title-field')),
        'Miete',
      );
      await tester.dragFrom(const Offset(400, 300), const Offset(0, -500));
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('recurring-save-button')),
      );
      expect(find.text(l10n.recurringSavedWithOccurrences(1)), findsOneWidget);
      expect(await _occurrences(db), <String>['2026-01-24']);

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
      expect(rule.title, 'Miete');
      expect(rule.amountCents, 2500);
      expect(rule.nextDueDate, '2026-04-24');
    },
  );
}
