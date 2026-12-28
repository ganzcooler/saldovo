import 'package:drift/drift.dart' show QueryRow;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/features/accounts/presentation/account_form_screen.dart';
import 'package:saldovo/features/backup/presentation/backup_restore_screen.dart';
import 'package:saldovo/features/onboarding/presentation/onboarding_welcome_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

import '../support/journey_harness.dart';

Future<int> _count(JourneyHarness h, String table) async {
  return h.dbOp((AppDatabase db) async {
    final QueryRow row = await db
        .customSelect('SELECT COUNT(*) AS c FROM $table')
        .getSingle();
    return row.read<int>('c');
  });
}

Future<Set<String>> _categoryNames(JourneyHarness h) async {
  return h.dbOp((AppDatabase db) async {
    final List<QueryRow> rows = await db
        .customSelect('SELECT name FROM categories')
        .get();
    return rows.map((QueryRow row) => row.read<String>('name')).toSet();
  });
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 1: onboarding account creation stores opening balance and seeds '
    'all 16 categories atomically',
    (WidgetTester tester) async {
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        completedOnboarding: false,
      );

      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.text('Saldovo'), findsOneWidget);
      expect(find.text('Überspringen'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('onboarding-restore-button')),
        findsOneWidget,
      );

      await h.tap(find.text('Konto anlegen'));
      await h.waitFor(find.byType(AccountFormScreen));

      await h.enterText(
        find.byKey(const ValueKey<String>('account-name-field')),
        'Girokonto',
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('account-balance-field')),
        '1.234,56',
      );
      await h.tap(find.text('Speichern'));

      await h.waitFor(find.byType(StartScreen));
      expect(find.text('Girokonto'), findsWidgets);
      expect(find.text(AppFormats.currencyCents(123456)), findsWidgets);

      expect(await _count(h, 'accounts'), 1);
      expect(await _count(h, 'transactions'), 1);
      expect(await _count(h, 'categories'), 16);
      final Set<String> names = await _categoryNames(h);
      expect(
        names,
        containsAll(<String>[
          'Lebensmittel',
          'Wohnen',
          'Mobilität',
          'Haushalt',
          'Gesundheit',
          'Kleidung',
          'Freizeit & Hobby',
          'Restaurants & Cafés',
          'Reisen',
          'Bildung',
          'Versicherungen',
          'Abos & Verträge',
          'Geschenke',
          'Gehalt',
          'Erstattungen',
          'Sonstiges',
        ]),
      );
      final List<QueryRow> rows = await h.dbOp(
        (AppDatabase db) => db
            .customSelect('SELECT title, type, amount_cents FROM transactions')
            .get(),
      );
      expect(rows.single.read<String>('title'), 'Anfangsbestand');
      expect(rows.single.read<String>('type'), 'adjustment');
      expect(rows.single.read<int>('amount_cents'), 123456);
      final QueryRow prefs = await h.dbOp(
        (AppDatabase db) => db
            .customSelect(
              'SELECT onboarding_completed FROM user_preferences WHERE id = 1',
            )
            .getSingle(),
      );
      expect(prefs.read<bool>('onboarding_completed'), isTrue);
    },
  );

  testWidgets(
    'journey 1: skip completes onboarding, seeds 16 categories and shows the '
    'start empty state without creating an account',
    (WidgetTester tester) async {
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        completedOnboarding: false,
      );
      await h.tap(find.text('Überspringen'));

      await h.waitFor(find.byType(StartScreen));
      expect(find.text('Noch keine Konten'), findsOneWidget);
      expect(find.text('Konto anlegen'), findsOneWidget);
      expect(await _count(h, 'accounts'), 0);
      expect(await _count(h, 'transactions'), 0);
      expect(await _count(h, 'categories'), 16);
    },
  );

  testWidgets('journey 1: restore entry opens the restore flow from onboarding '
      'and returning keeps onboarding open', (WidgetTester tester) async {
    final JourneyHarness h = await JourneyHarness.start(
      tester,
      completedOnboarding: false,
    );

    await h.tap(
      find.byKey(const ValueKey<String>('onboarding-restore-button')),
    );
    await h.waitFor(find.byType(BackupRestoreScreen));
    expect(find.text('Backup wiederherstellen'), findsWidgets);

    await h.tap(find.byTooltip('Zurück'));
    await h.waitFor(find.byType(OnboardingWelcomeScreen));
    expect(find.byType(BackupRestoreScreen), findsNothing);
    expect(await _count(h, 'accounts'), 0);
    expect(await _count(h, 'categories'), 0);
  });
}
