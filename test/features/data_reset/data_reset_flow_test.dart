import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/diagnostics/diagnostics_exporter.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/app_lock/data/app_lock_authenticator_provider.dart';
import 'package:saldovo/features/app_lock/data/app_lock_settings_repository_provider.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_authenticator.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_settings.dart';
import 'package:saldovo/features/backup/presentation/backup_create_screen.dart';
import 'package:saldovo/features/data_reset/data/data_reset_providers.dart';
import 'package:saldovo/features/data_reset/presentation/data_reset_failure_screen.dart';
import 'package:saldovo/features/data_reset/presentation/data_reset_progress_screen.dart';
import 'package:saldovo/features/data_reset/presentation/data_reset_screen.dart';
import 'package:saldovo/features/onboarding/presentation/onboarding_welcome_screen.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/presentation/more_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

import '../../helpers/data_reset_fakes.dart';
import '../../helpers/database_fixture.dart';
import '../../helpers/fake_app_lock.dart';

class _FakeDiagnosticsExporter implements DiagnosticsExporter {
  int calls = 0;
  Object? lastError;

  @override
  Future<String> export({Object? lastError}) async {
    calls++;
    this.lastError = lastError;
    return '/tmp/diagnostics.txt';
  }
}

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _pumpApp(
  WidgetTester tester, {
  required AppDatabase database,
  required List<Override> overrides,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: <Override>[
        appDatabaseOpenerProvider.overrideWithValue(() async => database),
        ...overrides,
      ],
      child: const SaldovoApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _dockButton(String label) {
  return find.descendant(
    of: find.byType(SaldovoDock),
    matching: find.bySemanticsLabel(label),
  );
}

Future<void> _openDataReset(WidgetTester tester, AppLocalizations l10n) async {
  await tester.tap(_dockButton(l10n.tabMore));
  await tester.pumpAndSettle();
  expect(find.byType(MoreScreen), findsOneWidget);
  final Finder row = find.text(l10n.moreDeleteAllData);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
  expect(find.byType(DataResetScreen), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'More entry warns, requires the checkbox, returns from the optional '
    'pre-backup flow and resets to onboarding with fresh seeded categories',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final AppLocalizations l10n = await _l10n();
      final AppDatabase oldDb = AppDatabase(NativeDatabase.memory());
      addTearDown(oldDb.close);
      await DbFixture(oldDb).addAccount(name: 'Altbestand');
      await DriftUserPreferencesRepository(oldDb).setOnboardingCompleted(true);
      final AppDatabase freshDb = AppDatabase(NativeDatabase.memory());
      addTearDown(freshDb.close);
      final FakeDataResetRunner runner = FakeDataResetRunner()
        ..onReset = (int call) async => freshDb;
      final FakeAppLockSettingsRepository lockRepository =
          FakeAppLockSettingsRepository();
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator();

      await _pumpApp(
        tester,
        database: oldDb,
        overrides: <Override>[
          dataResetRunnerProvider.overrideWithValue(runner),
          appLockSettingsRepositoryProvider.overrideWithValue(lockRepository),
          appLockAuthenticatorProvider.overrideWithValue(authenticator),
        ],
      );
      expect(find.byType(StartScreen), findsOneWidget);

      await _openDataReset(tester, l10n);
      expect(find.text(l10n.dataResetWarningTitle), findsOneWidget);
      expect(find.text(l10n.dataResetConsequenceData), findsOneWidget);
      expect(find.text(l10n.dataResetConsequenceSettings), findsOneWidget);
      expect(find.text(l10n.dataResetConsequenceRestart), findsOneWidget);
      expect(find.text(l10n.backupPassphraseLabel), findsNothing);
      expect(authenticator.authenticateCalls, 0);

      final Finder confirm = find.byKey(
        const ValueKey<String>('data-reset-confirm-button'),
      );
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('data-reset-create-backup')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('data-reset-create-backup')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackupCreateScreen), findsOneWidget);
      await tester.tap(find.byTooltip(l10n.actionBack));
      await tester.pumpAndSettle();
      expect(find.byType(DataResetScreen), findsOneWidget);
      expect(find.text(l10n.dataResetWarningTitle), findsOneWidget);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('data-reset-confirm-checkbox')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('data-reset-confirm-checkbox')),
      );
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);

      final Completer<void> gate = Completer<void>();
      runner
        ..gate = gate
        ..gateOnCall = 1;
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pump();
      expect(find.byType(DataResetProgressScreen), findsOneWidget);
      expect(find.byType(StartScreen), findsNothing);
      expect(find.byType(OnboardingWelcomeScreen), findsNothing);
      expect(find.text(l10n.actionCancel), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(runner.calls, 1);
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      expect(find.byType(StartScreen), findsNothing);
      expect(find.text('Altbestand'), findsNothing);

      await tester.ensureVisible(find.text(l10n.onboardingSkip));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.onboardingSkip));
      await tester.pumpAndSettle();
      expect(find.byType(StartScreen), findsOneWidget);
      final List<CategoryRow> categories = await freshDb
          .select(freshDb.categories)
          .get();
      expect(categories, hasLength(16));
      expect(await freshDb.select(freshDb.accounts).get(), isEmpty);
      final UserPreferencesRow prefs = await freshDb
          .select(freshDb.userPreferencesTable)
          .getSingle();
      expect(prefs.onboardingCompleted, isTrue);
      semantics.dispose();
    },
  );

  testWidgets(
    'active App Lock gates the reset warning behind device authentication',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final AppLocalizations l10n = await _l10n();
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
      final FakeAppLockSettingsRepository lockRepository =
          FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
        ..queuedResults.add(AppLockAuthResult.authenticated);

      await _pumpApp(
        tester,
        database: db,
        overrides: <Override>[
          dataResetRunnerProvider.overrideWithValue(FakeDataResetRunner()),
          appLockSettingsRepositoryProvider.overrideWithValue(lockRepository),
          appLockAuthenticatorProvider.overrideWithValue(authenticator),
        ],
      );
      expect(find.byType(StartScreen), findsOneWidget);
      expect(authenticator.authenticateCalls, 1);

      await _openDataReset(tester, l10n);
      expect(authenticator.authenticateCalls, 2);
      expect(authenticator.lastReason, l10n.dataResetAuthReason);
      expect(find.text(l10n.dataResetAuthRequired), findsOneWidget);
      expect(find.text(l10n.dataResetWarningTitle), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('data-reset-confirm-button')),
        findsNothing,
      );

      authenticator.queuedResults.add(AppLockAuthResult.authenticated);
      await tester.tap(
        find.byKey(const ValueKey<String>('data-reset-authenticate-button')),
      );
      await tester.pumpAndSettle();
      expect(authenticator.authenticateCalls, 3);
      expect(find.text(l10n.dataResetWarningTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('data-reset-confirm-button')),
        findsOneWidget,
      );
      semantics.dispose();
    },
  );

  testWidgets(
    'failed reset shows blocking failure page and repeated idempotent retries '
    'eventually open onboarding; diagnostics export uses the last error',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final AppLocalizations l10n = await _l10n();
      final AppDatabase oldDb = AppDatabase(NativeDatabase.memory());
      addTearDown(oldDb.close);
      await DriftUserPreferencesRepository(oldDb).setOnboardingCompleted(true);
      final AppDatabase freshDb = AppDatabase(NativeDatabase.memory());
      addTearDown(freshDb.close);
      final FakeDataResetRunner runner = FakeDataResetRunner()
        ..errors.addAll(<Object>[
          const StorageFailure(),
          const StorageFailure(),
        ])
        ..onReset = (int call) async => freshDb;
      final _FakeDiagnosticsExporter exporter = _FakeDiagnosticsExporter();

      await _pumpApp(
        tester,
        database: oldDb,
        overrides: <Override>[
          dataResetRunnerProvider.overrideWithValue(runner),
          diagnosticsExporterProvider.overrideWithValue(exporter),
          appLockSettingsRepositoryProvider.overrideWithValue(
            FakeAppLockSettingsRepository(),
          ),
          appLockAuthenticatorProvider.overrideWithValue(
            FakeAppLockAuthenticator(),
          ),
        ],
      );
      await _openDataReset(tester, l10n);
      await tester.tap(
        find.byKey(const ValueKey<String>('data-reset-confirm-checkbox')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('data-reset-confirm-button')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DataResetFailureScreen), findsOneWidget);
      expect(find.text(l10n.dataResetFailureTitle), findsOneWidget);
      expect(find.byType(OnboardingWelcomeScreen), findsNothing);
      expect(find.byType(StartScreen), findsNothing);
      expect(runner.calls, 1);

      await tester.tap(
        find.byKey(const ValueKey<String>('data-reset-diagnostics')),
      );
      await tester.pumpAndSettle();
      expect(exporter.calls, 1);
      expect(exporter.lastError, isA<StorageFailure>());
      expect(find.text(l10n.bootstrapDiagnosticsExported), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('data-reset-retry')));
      await tester.pumpAndSettle();
      expect(runner.calls, 2);
      expect(find.byType(DataResetFailureScreen), findsOneWidget);
      expect(find.byType(OnboardingWelcomeScreen), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('data-reset-retry')));
      await tester.pumpAndSettle();
      expect(runner.calls, 3);
      expect(find.byType(DataResetFailureScreen), findsNothing);
      expect(find.byType(OnboardingWelcomeScreen), findsOneWidget);
      semantics.dispose();
    },
  );
}
