import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/errors/error_messages.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/app_lock/data/app_lock_authenticator_provider.dart';
import 'package:saldovo/features/app_lock/data/app_lock_settings_repository_provider.dart';
import 'package:saldovo/features/app_lock/data/system_settings_launcher_provider.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_authenticator.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_settings.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_settings_screen.dart';

import '../../helpers/fake_app_lock.dart';
import '../../helpers/pump_app.dart';

List<Override> _overrides(
  FakeAppLockSettingsRepository repository,
  FakeAppLockAuthenticator authenticator, {
  FakeSystemSettingsLauncher? launcher,
}) {
  return <Override>[
    appLockSettingsRepositoryProvider.overrideWithValue(repository),
    appLockAuthenticatorProvider.overrideWithValue(authenticator),
    if (launcher != null)
      systemSettingsLauncherProvider.overrideWithValue(launcher),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows the non-encryption note and availability progress while '
      'checking, then enables the switch', (WidgetTester tester) async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository();
    final Completer<bool> availability = Completer<bool>();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..pendingAvailabilityCompleter = availability;
    await pumpTestApp(
      tester,
      const AppLockSettingsScreen(),
      overrides: _overrides(repository, authenticator),
    );
    await tester.pump();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );

    expect(find.text(l10n.appLockNotEncryptionNote), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('app-lock-availability-progress')),
      findsOneWidget,
    );
    expect(find.text(l10n.appLockCheckingAvailability), findsOneWidget);
    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey<String>('app-lock-switch')))
          .onChanged,
      isNull,
    );

    availability.complete(true);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('app-lock-availability-progress')),
      findsNothing,
    );
    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey<String>('app-lock-switch')))
          .onChanged,
      isNotNull,
    );
    expect(authenticator.availabilityChecks, 1);
  });

  testWidgets('no device lock disables the switch with an Android security '
      'settings explanation and actionable link', (WidgetTester tester) async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..available = false;
    final FakeSystemSettingsLauncher launcher = FakeSystemSettingsLauncher();
    await pumpTestApp(
      tester,
      const AppLockSettingsScreen(),
      overrides: _overrides(repository, authenticator, launcher: launcher),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    expect(find.text(l10n.appLockNoDeviceLockTitle), findsOneWidget);
    expect(find.text(l10n.appLockNoDeviceLockDescription), findsOneWidget);
    expect(
      tester
          .widget<Switch>(find.byKey(const ValueKey<String>('app-lock-switch')))
          .onChanged,
      isNull,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('app-lock-open-security-settings')),
    );
    await tester.pumpAndSettle();
    expect(launcher.calls, 1);
    expect(find.text(l10n.appLockOpenSecuritySettingsError), findsNothing);

    launcher.failNext = true;
    await tester.tap(
      find.byKey(const ValueKey<String>('app-lock-open-security-settings')),
    );
    await tester.pumpAndSettle();
    expect(launcher.calls, 2);
    expect(find.text(l10n.appLockOpenSecuritySettingsError), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, l10n.actionRetry));
    await tester.pumpAndSettle();
    expect(launcher.calls, 3);
    expect(find.text(l10n.appLockOpenSecuritySettingsError), findsNothing);
  });

  testWidgets('enabling authenticates first, cancel is neutral and timeout '
      'options appear only when enabled', (WidgetTester tester) async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.addAll(<AppLockAuthResult>[
        AppLockAuthResult.canceled,
        AppLockAuthResult.authenticated,
      ]);
    await pumpTestApp(
      tester,
      const AppLockSettingsScreen(),
      overrides: _overrides(repository, authenticator),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    final Finder switchFinder = find.byKey(
      const ValueKey<String>('app-lock-switch'),
    );
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
    expect(
      find.byKey(const ValueKey<String>('app-lock-timeout')),
      findsNothing,
    );

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(authenticator.authenticateCalls, 1);
    expect(repository.stored.enabled, isFalse);
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
    expect(find.text(l10n.appLockLockoutMessage), findsNothing);
    expect(find.text(l10n.appLockAuthFailedMessage), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('app-lock-timeout')),
      findsNothing,
    );

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(authenticator.authenticateCalls, 2);
    expect(authenticator.lastReason, l10n.appLockAuthReasonEnable);
    expect(repository.stored.enabled, isTrue);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    expect(
      find.byKey(const ValueKey<String>('app-lock-timeout')),
      findsOneWidget,
    );
    for (final String label in <String>[
      l10n.appLockTimeoutImmediate,
      l10n.appLockTimeout30Seconds,
      l10n.appLockTimeout1Minute,
      l10n.appLockTimeout5Minutes,
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    final SegmentedButton<AppLockTimeout> picker = tester
        .widget<SegmentedButton<AppLockTimeout>>(
          find.byKey(const ValueKey<String>('app-lock-timeout')),
        );
    expect(picker.selected, <AppLockTimeout>{AppLockTimeout.oneMinute});

    await tester.tap(find.text(l10n.appLockTimeout30Seconds));
    await tester.pumpAndSettle();
    expect(repository.stored.timeout, AppLockTimeout.thirtySeconds);
    expect(
      tester
          .widget<SegmentedButton<AppLockTimeout>>(
            find.byKey(const ValueKey<String>('app-lock-timeout')),
          )
          .selected,
      <AppLockTimeout>{AppLockTimeout.thirtySeconds},
    );
  });

  testWidgets('disabling requires fresh device authentication', (
    WidgetTester tester,
  ) async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.addAll(<AppLockAuthResult>[
        AppLockAuthResult.canceled,
        AppLockAuthResult.authenticated,
      ]);
    await pumpTestApp(
      tester,
      const AppLockSettingsScreen(),
      overrides: _overrides(repository, authenticator),
    );
    await tester.pumpAndSettle();
    final Finder switchFinder = find.byKey(
      const ValueKey<String>('app-lock-switch'),
    );
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    expect(
      find.byKey(const ValueKey<String>('app-lock-timeout')),
      findsOneWidget,
    );

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(repository.stored.enabled, isTrue);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    expect(find.byKey(const ValueKey<String>('app-lock-issue')), findsNothing);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(authenticator.lastReason, 'App-Sperre deaktivieren');
    expect(repository.stored.enabled, isFalse);
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
    expect(
      find.byKey(const ValueKey<String>('app-lock-timeout')),
      findsNothing,
    );
  });

  testWidgets('lockout and missing biometrics show an inline error with '
      'device fallback retry and keep state', (WidgetTester tester) async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.addAll(<AppLockAuthResult>[
        AppLockAuthResult.lockout,
        AppLockAuthResult.authenticated,
        AppLockAuthResult.noBiometricHardware,
        AppLockAuthResult.authenticated,
      ]);
    await pumpTestApp(
      tester,
      const AppLockSettingsScreen(),
      overrides: _overrides(repository, authenticator),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    final Finder switchFinder = find.byKey(
      const ValueKey<String>('app-lock-switch'),
    );

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(find.text(l10n.appLockLockoutMessage), findsOneWidget);
    expect(find.text(l10n.appLockRetryDeviceCredential), findsOneWidget);
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
    expect(repository.stored.enabled, isFalse);

    await tester.tap(
      find.byKey(const ValueKey<String>('app-lock-issue-action')),
    );
    await tester.pumpAndSettle();
    expect(repository.stored.enabled, isTrue);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    expect(find.byKey(const ValueKey<String>('app-lock-issue')), findsNothing);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(find.text(l10n.appLockNoBiometricHardwareMessage), findsOneWidget);
    expect(find.text(l10n.appLockRetryDeviceCredential), findsOneWidget);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    expect(repository.stored.enabled, isTrue);

    await tester.tap(
      find.byKey(const ValueKey<String>('app-lock-issue-action')),
    );
    await tester.pumpAndSettle();
    expect(repository.stored.enabled, isFalse);
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
  });

  testWidgets('settings write failure shows error banner and retries', (
    WidgetTester tester,
  ) async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository()..failNextWrite = true;
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.addAll(<AppLockAuthResult>[
        AppLockAuthResult.authenticated,
        AppLockAuthResult.authenticated,
      ]);
    await pumpTestApp(
      tester,
      const AppLockSettingsScreen(),
      overrides: _overrides(repository, authenticator),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    final Finder switchFinder = find.byKey(
      const ValueKey<String>('app-lock-switch'),
    );

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(repository.stored.enabled, isFalse);
    expect(tester.widget<Switch>(switchFinder).value, isFalse);
    expect(
      find.text(appErrorMessage(const StorageFailure(), l10n)),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(TextButton, l10n.actionRetry));
    await tester.pumpAndSettle();
    expect(repository.stored.enabled, isTrue);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);
    expect(
      find.text(appErrorMessage(const StorageFailure(), l10n)),
      findsNothing,
    );
  });

  testWidgets('reflows at 200 % text without clipping essential content', (
    WidgetTester tester,
  ) async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator();
    await pumpTestApp(
      tester,
      const AppLockSettingsScreen(),
      overrides: _overrides(repository, authenticator),
      textScale: 2.0,
      surfaceSize: const Size(320, 568),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    expect(tester.takeException(), isNull);
    expect(find.text(l10n.appLockNotEncryptionNote), findsOneWidget);
    await tester.ensureVisible(find.text(l10n.appLockTimeoutTitle));
    await tester.pumpAndSettle();
    expect(find.text(l10n.appLockTimeoutTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
