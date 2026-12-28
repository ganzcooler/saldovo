import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/lifecycle/system_surface_guard.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/app_lock/data/app_lock_authenticator_provider.dart';
import 'package:saldovo/features/app_lock/data/app_lock_settings_repository_provider.dart';
import 'package:saldovo/features/app_lock/data/system_settings_launcher_provider.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_authenticator.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_settings.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_controller.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_screen.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/data/user_preferences_repository_provider.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

import '../../helpers/database_fixture.dart';
import '../../helpers/fake_app_lock.dart';

Future<void> _pumpApp(
  WidgetTester tester, {
  required AppDatabase db,
  required FakeAppLockSettingsRepository repository,
  required FakeAppLockAuthenticator authenticator,
  DateTime Function()? clock,
  FakeSystemSettingsLauncher? settingsLauncher,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        appDatabaseOpenerProvider.overrideWithValue(() async => db),
        userPreferencesRepositoryProvider.overrideWithValue(
          DriftUserPreferencesRepository(db),
        ),
        appLockSettingsRepositoryProvider.overrideWithValue(repository),
        appLockAuthenticatorProvider.overrideWithValue(authenticator),
        if (clock != null) appLockClockProvider.overrideWithValue(clock),
        if (settingsLauncher != null)
          systemSettingsLauncherProvider.overrideWithValue(settingsLauncher),
      ],
      child: const SaldovoApp(),
    ),
  );
}

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cold start shows a neutral lock screen without finance '
      'content, auto-prompts, stays locked on cancel and opens shell after '
      'unlock', (WidgetTester tester) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final DbFixture fx = DbFixture(db);
    await fx.addAccount(name: 'Geheimkonto');
    await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator();
    final SemanticsHandle semantics = tester.ensureSemantics();

    await _pumpApp(
      tester,
      db: db,
      repository: repository,
      authenticator: authenticator,
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();

    expect(find.byType(AppLockScreen), findsOneWidget);
    expect(find.byType(StartScreen), findsNothing);
    expect(find.byType(SaldovoDock), findsNothing);
    expect(find.text('Geheimkonto'), findsNothing);
    expect(find.textContaining('€'), findsNothing);
    expect(authenticator.authenticateCalls, 1);
    expect(authenticator.lastReason, l10n.appLockAuthReasonUnlock);
    expect(
      tester.getSemantics(find.text(l10n.appLockLockedTitle)),
      isSemantics(
        label: l10n.appLockLockedTitle,
        isHeader: true,
        isFocused: true,
      ),
    );
    expect(
      tester.getSemantics(
        find.byKey(const ValueKey<String>('app-lock-unlock-button')),
      ),
      isSemantics(label: l10n.appLockUnlock, isButton: true),
    );
    // Cancellation keeps the app locked without an error.
    expect(find.byKey(const ValueKey<String>('app-lock-issue')), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('app-lock-unlock-button')),
    );
    await tester.pumpAndSettle();
    expect(authenticator.authenticateCalls, 2);
    expect(find.byType(AppLockScreen), findsOneWidget);

    authenticator.queuedResults.add(AppLockAuthResult.authenticated);
    await tester.tap(
      find.byKey(const ValueKey<String>('app-lock-unlock-button')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppLockScreen), findsNothing);
    expect(find.byType(StartScreen), findsOneWidget);
    expect(find.byType(SaldovoDock), findsOneWidget);
    semantics.dispose();
  });

  for (final ({AppLockAuthResult result, String messageKey}) scenario
      in <({AppLockAuthResult result, String messageKey})>[
        (result: AppLockAuthResult.lockout, messageKey: 'lockout'),
        (
          result: AppLockAuthResult.noBiometricHardware,
          messageKey: 'no-hardware',
        ),
      ]) {
    testWidgets('lock screen handles ${scenario.messageKey} with a device '
        'fallback and no bypass', (WidgetTester tester) async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
      final FakeAppLockSettingsRepository repository =
          FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
        ..queuedResults.add(scenario.result);
      await _pumpApp(
        tester,
        db: db,
        repository: repository,
        authenticator: authenticator,
      );
      await tester.pumpAndSettle();
      final AppLocalizations l10n = await _l10n();
      final String expectedMessage =
          scenario.result == AppLockAuthResult.lockout
          ? l10n.appLockLockoutMessage
          : l10n.appLockNoBiometricHardwareMessage;

      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(find.byType(StartScreen), findsNothing);
      expect(find.text(expectedMessage), findsOneWidget);
      expect(find.text(l10n.appLockUnlockDeviceCredential), findsOneWidget);

      authenticator.queuedResults.add(AppLockAuthResult.authenticated);
      await tester.tap(find.text(l10n.appLockUnlockDeviceCredential));
      await tester.pumpAndSettle();
      expect(find.byType(AppLockScreen), findsNothing);
      expect(find.byType(StartScreen), findsOneWidget);
    });
  }

  testWidgets('lock screen without device credential explains and links to '
      'Android security settings without bypassing the lock', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.add(AppLockAuthResult.noDeviceCredential);
    final FakeSystemSettingsLauncher launcher = FakeSystemSettingsLauncher();
    await _pumpApp(
      tester,
      db: db,
      repository: repository,
      authenticator: authenticator,
      settingsLauncher: launcher,
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();

    expect(find.byType(AppLockScreen), findsOneWidget);
    expect(find.byType(StartScreen), findsNothing);
    expect(find.text(l10n.appLockNoDeviceCredentialMessage), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('app-lock-open-security-settings')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('app-lock-open-security-settings')),
    );
    await tester.pumpAndSettle();
    expect(launcher.calls, 1);
    expect(find.byType(AppLockScreen), findsOneWidget);
    expect(find.byType(StartScreen), findsNothing);
  });

  testWidgets('unlock shows inline progress while the system dialog is open '
      'and cancellation re-enables the button', (WidgetTester tester) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
    final Completer<AppLockAuthResult> dialog = Completer<AppLockAuthResult>();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..pendingCompleter = dialog;
    await _pumpApp(
      tester,
      db: db,
      repository: repository,
      authenticator: authenticator,
    );
    await tester.pump();
    await tester.pump();
    final AppLocalizations l10n = await _l10n();

    expect(find.byType(AppLockScreen), findsOneWidget);
    expect(find.text(l10n.appLockUnlocking), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('app-lock-unlock-button')),
          )
          .onPressed,
      isNull,
    );

    dialog.complete(AppLockAuthResult.canceled);
    await tester.pumpAndSettle();
    expect(find.byType(AppLockScreen), findsOneWidget);
    expect(find.text(l10n.appLockUnlocking), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('app-lock-unlock-button')),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('recurring catch-up runs only after the cold-start lock is '
      'unlocked', (WidgetTester tester) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final DbFixture fx = DbFixture(db);
    final String accountId = (await fx.addAccount(name: 'Girokonto')).id;
    final String categoryId = (await fx.addCategory(name: 'Wohnen')).id;
    await fx.addRecurringRule(
      accountId: accountId,
      categoryId: categoryId,
      startDate: '2020-01-31',
      anchorMonth: 1,
      anchorDay: 31,
      nextDueDate: '2020-01-31',
      endDate: '2020-01-31',
    );
    await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator();
    await _pumpApp(
      tester,
      db: db,
      repository: repository,
      authenticator: authenticator,
    );
    await tester.pumpAndSettle();

    Future<int> transactionCount() async {
      final rows = await db
          .customSelect('SELECT COUNT(*) AS c FROM transactions')
          .getSingle();
      return rows.read<int>('c');
    }

    expect(find.byType(AppLockScreen), findsOneWidget);
    expect(await transactionCount(), 0);

    authenticator.queuedResults.add(AppLockAuthResult.authenticated);
    await tester.tap(
      find.byKey(const ValueKey<String>('app-lock-unlock-button')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
    expect(await transactionCount(), 1);
  });

  testWidgets('pause/resume with injected clock locks after timeout but not '
      'during a system surface, and unlocks back to the shell', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await DriftUserPreferencesRepository(db).setOnboardingCompleted(true);
    DateTime now = DateTime(2026, 1, 1, 12);
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(
          const AppLockSettings(
            enabled: true,
            timeout: AppLockTimeout.thirtySeconds,
          ),
        );
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.add(AppLockAuthResult.authenticated);
    await _pumpApp(
      tester,
      db: db,
      repository: repository,
      authenticator: authenticator,
      clock: () => now,
    );
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
    expect(authenticator.authenticateCalls, 1);

    // Short trip below the timeout stays unlocked.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    now = now.add(const Duration(seconds: 29));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
    expect(find.byType(AppLockScreen), findsNothing);
    expect(authenticator.authenticateCalls, 1);

    // A system surface (file picker/share sheet) suppresses the timeout lock.
    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(SaldovoApp)),
      listen: false,
    );
    final SystemSurfaceGuard guard = container.read(systemSurfaceGuardProvider);
    final Completer<void> surface = Completer<void>();
    final Future<void> active = guard.run(() => surface.future);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    now = now.add(const Duration(minutes: 10));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
    expect(find.byType(AppLockScreen), findsNothing);
    expect(authenticator.authenticateCalls, 1);
    surface.complete();
    await active;
    await tester.pump();

    // Real background trip reaching the timeout locks.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    now = now.add(const Duration(seconds: 30));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(AppLockScreen), findsOneWidget);
    expect(find.byType(StartScreen), findsNothing);
    expect(authenticator.authenticateCalls, 2);

    authenticator.queuedResults.add(AppLockAuthResult.authenticated);
    await tester.tap(
      find.byKey(const ValueKey<String>('app-lock-unlock-button')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppLockScreen), findsNothing);
    expect(find.byType(StartScreen), findsOneWidget);
    expect(authenticator.authenticateCalls, 3);
  });
}
