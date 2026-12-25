import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/backup/data/backup_providers.dart';
import 'package:saldovo/features/backup/presentation/backup_restore_screen.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/onboarding/presentation/onboarding_welcome_screen.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/presentation/more_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

import '../../helpers/database_fixture.dart';
import '../../helpers/restore_fakes.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _pumpApp(
  WidgetTester tester,
  AppDatabase db,
  FakeBackupRestoreService service,
) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: <Override>[
        appDatabaseOpenerProvider.overrideWithValue(() async => db),
        backupRestoreServiceProvider.overrideWithValue(service),
      ],
      child: const SaldovoApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _goThroughFlowToConfirm(
  WidgetTester tester,
  FakeBackupRestoreService service,
) async {
  await _tap(
    tester,
    find.byKey(const ValueKey<String>('onboarding-restore-button')),
  );
  expect(find.byType(BackupRestoreScreen), findsOneWidget);

  service.pickNext = fakePickedFile();
  await _tap(tester, find.byKey(const ValueKey<String>('restore-pick-button')));
  expect(
    find.byKey(const ValueKey<String>('restore-preview-continue')),
    findsOneWidget,
  );
  await _tap(
    tester,
    find.byKey(const ValueKey<String>('restore-preview-continue')),
  );
  await tester.enterText(
    find.byKey(const ValueKey<String>('restore-passphrase-field')),
    'correct horse battery staple',
  );
  await _tap(
    tester,
    find.byKey(const ValueKey<String>('restore-verify-button')),
  );
  expect(
    find.byKey(const ValueKey<String>('restore-confirm-title')),
    findsOneWidget,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  testWidgets(
    'successful restore from onboarding skips onboarding and opens the shell '
    'with restored data',
    (WidgetTester tester) async {
      await DbFixture(db).addAccount(
        id: '01900000-0000-7000-8000-000000000401',
        name: 'Wiederhergestellt',
      );
      final FakeBackupRestoreService service = FakeBackupRestoreService();
      await _pumpApp(tester, db, service);
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);

      await _goThroughFlowToConfirm(tester, service);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-replace-all-button')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.byType(OnboardingWelcomeScreen), findsNothing);
      expect(find.text('Wiederhergestellt'), findsOneWidget);
      final UserPreferencesRow prefs = await db
          .select(db.userPreferencesTable)
          .getSingle();
      expect(prefs.onboardingCompleted, isTrue);
      expect(service.executedPlans, hasLength(1));
    },
  );

  testWidgets(
    'failure before swap from onboarding returns to welcome and leaves live '
    'data unchanged',
    (WidgetTester tester) async {
      await DbFixture(db).addAccount(
        id: '01900000-0000-7000-8000-000000000402',
        name: 'Altbestand',
      );
      final FakeBackupRestoreService service = FakeBackupRestoreService()
        ..executeError = const StorageFailure(kind: StorageFailureKind.full);
      await _pumpApp(tester, db, service);
      await _goThroughFlowToConfirm(tester, service);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-replace-all-button')),
      );
      expect(
        find.byKey(const ValueKey<String>('restore-execute-error')),
        findsOneWidget,
      );
      expect(find.text('Altbestand'), findsNothing);

      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      await _tap(tester, find.byTooltip(l10n.actionBack));
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.byType(BackupRestoreScreen), findsNothing);
      final AccountRow account = await db.select(db.accounts).getSingle();
      expect(account.name, 'Altbestand');
      final UserPreferencesRow? prefs = await db
          .select(db.userPreferencesTable)
          .getSingleOrNull();
      expect(prefs?.onboardingCompleted ?? false, isFalse);
    },
  );

  testWidgets(
    'wrong passphrase during onboarding stays in the flow with generic error '
    'and back returns to welcome',
    (WidgetTester tester) async {
      final FakeBackupRestoreService service = FakeBackupRestoreService()
        ..verifyError = const CryptoFailure(
          kind: CryptoFailureKind.wrongPassphrase,
        );
      await _pumpApp(tester, db, service);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('onboarding-restore-button')),
      );
      service.pickNext = fakePickedFile();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-pick-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-preview-continue')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-passphrase-field')),
        'wrong passphrase',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-verify-button')),
      );
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );
      expect(find.text(l10n.errorCryptoWrongPassphrase), findsOneWidget);
      expect(find.byType(BackupRestoreScreen), findsOneWidget);
      await _tap(tester, find.byTooltip(l10n.actionBack));
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.byType(BackupRestoreScreen), findsNothing);
    },
  );

  testWidgets(
    'restore from More opens confirmation, shows success with counts and '
    'returns to More',
    (WidgetTester tester) async {
      await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
      final FakeBackupRestoreService service = FakeBackupRestoreService()
        ..verifyPlan = sampleRestorePlan(
          counts: <String, int>{
            'accounts': 5,
            'categories': 24,
            'transactions': 12345,
            'budgets': 4,
            'recurringRules': 2,
            'importBatches': 3,
          },
        );
      await _pumpApp(tester, db, service);
      expect(find.byType(StartScreen), findsOneWidget);
      final AppLocalizations l10n = await AppLocalizations.delegate.load(
        const Locale('de'),
      );

      await _tap(
        tester,
        find.descendant(
          of: find.byType(SaldovoDock),
          matching: find.bySemanticsLabel(l10n.tabMore),
        ),
      );
      expect(find.byType(MoreScreen), findsOneWidget);
      await _tap(tester, find.text(l10n.moreRestoreBackup));
      expect(find.byType(BackupRestoreScreen), findsOneWidget);

      service.pickNext = fakePickedFile();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-pick-button')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-preview-continue')),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-passphrase-field')),
        'correct horse battery staple',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-verify-button')),
      );
      expect(find.text('12.345'), findsOneWidget);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-replace-all-button')),
      );
      expect(
        find.byKey(const ValueKey<String>('restore-success-title')),
        findsOneWidget,
      );
      expect(find.text(l10n.restoreSuccessTitle), findsOneWidget);
      expect(find.text('12.345'), findsOneWidget);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-success-done')),
      );
      expect(find.byType(MoreScreen), findsOneWidget);
    },
  );
}
