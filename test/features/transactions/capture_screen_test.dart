import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/accounts/presentation/account_form_screen.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';
import 'package:saldovo/features/transactions/presentation/capture_screen.dart';

Future<AppDatabase> _completedOnboardingDb({bool completed = true}) async {
  final AppDatabase db = AppDatabase(NativeDatabase.memory());
  await DriftUserPreferencesRepository(db).setOnboardingCompleted(completed);
  return db;
}

Future<void> _pumpApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        appDatabaseOpenerProvider.overrideWithValue(() async => db),
      ],
      child: const SaldovoApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _dockButton(String semanticsLabel) {
  return find.descendant(
    of: find.byType(SaldovoDock),
    matching: find.bySemanticsLabel(semanticsLabel),
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterText(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pump();
}

Future<int> _count(AppDatabase db, String table) async {
  final row = await db
      .customSelect('SELECT COUNT(*) AS c FROM $table')
      .getSingle();
  return row.read<int>('c');
}

void main() {
  testWidgets(
    'capture blocks without account, creates one and returns preselecting the '
    'new account without seeding categories',
    (WidgetTester tester) async {
      final AppDatabase db = await _completedOnboardingDb();
      addTearDown(db.close);
      final SemanticsHandle handle = tester.ensureSemantics();
      await _pumpApp(tester, db);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      await tester.tap(_dockButton(l10n.captureSemanticsLabel));
      await tester.pumpAndSettle();
      expect(find.byType(CaptureScreen), findsOneWidget);
      expect(find.text(l10n.captureNeedsAccountTitle), findsOneWidget);
      expect(find.text(l10n.captureNeedsAccountDescription), findsOneWidget);

      await tester.ensureVisible(find.text(l10n.captureCreateAccount));
      await tester.pumpAndSettle();
      await _tap(tester, find.text(l10n.captureCreateAccount));
      expect(find.byType(AccountFormScreen), findsOneWidget);

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Girokonto',
      );
      await tester.ensureVisible(find.text(l10n.actionSave));
      await tester.pumpAndSettle();
      await _tap(tester, find.text(l10n.actionSave));

      expect(find.byType(CaptureScreen), findsOneWidget);
      expect(find.text(l10n.captureNeedsAccountTitle), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('capture-account-row')),
          matching: find.text('Girokonto'),
        ),
        findsOneWidget,
      );
      expect(await _count(db, 'accounts'), 1);
      expect(await _count(db, 'transactions'), 0);
      expect(await _count(db, 'categories'), 0);
      handle.dispose();
    },
  );

  testWidgets(
    'start empty state CTA creates an account and shows it on start without '
    'seeding categories',
    (WidgetTester tester) async {
      final AppDatabase db = await _completedOnboardingDb();
      addTearDown(db.close);
      await _pumpApp(tester, db);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.text(l10n.startNoAccountsTitle), findsOneWidget);
      await tester.ensureVisible(find.text(l10n.onboardingCreateAccount));
      await tester.pumpAndSettle();
      await _tap(tester, find.text(l10n.onboardingCreateAccount));
      expect(find.byType(AccountFormScreen), findsOneWidget);

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('account-name-field')),
        'Bargeld',
      );
      await tester.ensureVisible(find.text(l10n.actionSave));
      await tester.pumpAndSettle();
      await _tap(tester, find.text(l10n.actionSave));

      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.text('Bargeld'), findsOneWidget);
      expect(find.text(l10n.startNoAccountsTitle), findsNothing);
      expect(await _count(db, 'accounts'), 1);
      expect(await _count(db, 'categories'), 0);
    },
  );
}
