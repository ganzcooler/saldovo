import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/lifecycle/system_surface_guard.dart';
import 'package:saldovo/features/app_lock/data/app_lock_authenticator_provider.dart';
import 'package:saldovo/features/app_lock/data/app_lock_settings_repository_provider.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_authenticator.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_settings.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_controller.dart';

import '../../helpers/fake_app_lock.dart';

ProviderContainer _container({
  required FakeAppLockSettingsRepository repository,
  required FakeAppLockAuthenticator authenticator,
  required DateTime Function() clock,
}) {
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[
      appLockSettingsRepositoryProvider.overrideWithValue(repository),
      appLockAuthenticatorProvider.overrideWithValue(authenticator),
      appLockClockProvider.overrideWithValue(clock),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  late DateTime now;

  setUp(() {
    now = DateTime(2026, 1, 1, 12);
  });

  test('cold start defaults to unlocked and disabled', () async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator();
    final ProviderContainer container = _container(
      repository: repository,
      authenticator: authenticator,
      clock: () => now,
    );
    final AppLockController controller = container.read(
      appLockControllerProvider.notifier,
    );

    expect(await controller.initializeForColdStart(), isFalse);
    final AppLockState state = container.read(appLockControllerProvider);
    expect(state.settings.enabled, isFalse);
    expect(state.settings.timeout, AppLockTimeout.oneMinute);
    expect(state.locked, isFalse);
    expect(authenticator.authenticateCalls, 0);
  });

  test('cold start locks when enabled and unlocks only after auth', () async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator();
    final ProviderContainer container = _container(
      repository: repository,
      authenticator: authenticator,
      clock: () => now,
    );
    final AppLockController controller = container.read(
      appLockControllerProvider.notifier,
    );

    expect(await controller.initializeForColdStart(), isTrue);
    expect(container.read(appLockControllerProvider).locked, isTrue);

    authenticator.queuedResults.add(AppLockAuthResult.canceled);
    expect(await controller.unlock(reason: 'entsperren'), isFalse);
    expect(container.read(appLockControllerProvider).locked, isTrue);
    expect(container.read(appLockControllerProvider).lockIssue, isNull);

    authenticator.queuedResults.add(AppLockAuthResult.authenticated);
    expect(await controller.unlock(reason: 'entsperren'), isTrue);
    expect(container.read(appLockControllerProvider).locked, isFalse);
    expect(authenticator.lastReason, 'entsperren');
  });

  test('lock screen reports lockout, missing hardware and missing device '
      'credential without unlocking', () async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.addAll(<AppLockAuthResult>[
        AppLockAuthResult.lockout,
        AppLockAuthResult.lockout,
        AppLockAuthResult.noBiometricHardware,
        AppLockAuthResult.noDeviceCredential,
        AppLockAuthResult.failed,
      ]);
    final ProviderContainer container = _container(
      repository: repository,
      authenticator: authenticator,
      clock: () => now,
    );
    final AppLockController controller = container.read(
      appLockControllerProvider.notifier,
    );
    await controller.initializeForColdStart();

    expect(await controller.unlock(reason: 'r'), isFalse);
    expect(
      container.read(appLockControllerProvider).lockIssue,
      AppLockIssue.lockout,
    );
    // Device fallback retry still locked until auth succeeds.
    expect(await controller.unlock(reason: 'r'), isFalse);
    expect(
      container.read(appLockControllerProvider).lockIssue,
      AppLockIssue.lockout,
    );
    expect(await controller.unlock(reason: 'r'), isFalse);
    expect(
      container.read(appLockControllerProvider).lockIssue,
      AppLockIssue.noBiometricHardware,
    );
    expect(await controller.unlock(reason: 'r'), isFalse);
    expect(
      container.read(appLockControllerProvider).lockIssue,
      AppLockIssue.noDeviceCredential,
    );
    expect(
      container.read(appLockControllerProvider).availability,
      AppLockAvailability.unavailable,
    );
    expect(await controller.unlock(reason: 'r'), isFalse);
    expect(
      container.read(appLockControllerProvider).lockIssue,
      AppLockIssue.failed,
    );
    expect(container.read(appLockControllerProvider).locked, isTrue);
  });

  test('enabling and disabling require successful authentication', () async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator();
    final ProviderContainer container = _container(
      repository: repository,
      authenticator: authenticator,
      clock: () => now,
    );
    final AppLockController controller = container.read(
      appLockControllerProvider.notifier,
    );
    await controller.initializeForColdStart();
    await controller.checkAvailability();
    expect(
      container.read(appLockControllerProvider).availability,
      AppLockAvailability.available,
    );

    // Cancellation is neutral and changes nothing.
    authenticator.queuedResults.add(AppLockAuthResult.canceled);
    await controller.setEnabled(true, reason: 'enable');
    expect(repository.stored.enabled, isFalse);
    expect(container.read(appLockControllerProvider).settings.enabled, isFalse);
    expect(container.read(appLockControllerProvider).settingsIssue, isNull);
    expect(container.read(appLockControllerProvider).settingsBusy, isFalse);

    // Successful auth persists the new value.
    authenticator.queuedResults.add(AppLockAuthResult.authenticated);
    await controller.setEnabled(true, reason: 'enable');
    expect(repository.stored.enabled, isTrue);
    expect(container.read(appLockControllerProvider).settings.enabled, isTrue);
    expect(authenticator.authenticateCalls, 2);

    // Disabling requires a fresh auth; cancellation leaves it on.
    authenticator.queuedResults.add(AppLockAuthResult.canceled);
    await controller.setEnabled(false, reason: 'disable');
    expect(repository.stored.enabled, isTrue);
    expect(container.read(appLockControllerProvider).settings.enabled, isTrue);

    authenticator.queuedResults.add(AppLockAuthResult.authenticated);
    await controller.setEnabled(false, reason: 'disable');
    expect(repository.stored.enabled, isFalse);
    expect(container.read(appLockControllerProvider).settings.enabled, isFalse);
  });

  test('lockout and missing hardware in settings offer a retry without state '
      'change', () async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.addAll(<AppLockAuthResult>[
        AppLockAuthResult.lockout,
        AppLockAuthResult.noBiometricHardware,
        AppLockAuthResult.authenticated,
      ]);
    final ProviderContainer container = _container(
      repository: repository,
      authenticator: authenticator,
      clock: () => now,
    );
    final AppLockController controller = container.read(
      appLockControllerProvider.notifier,
    );
    await controller.initializeForColdStart();
    await controller.checkAvailability();

    await controller.setEnabled(true, reason: 'enable');
    expect(
      container.read(appLockControllerProvider).settingsIssue,
      AppLockIssue.lockout,
    );
    expect(container.read(appLockControllerProvider).settings.enabled, isFalse);
    expect(repository.stored.enabled, isFalse);

    await controller.retrySettingsAction();
    expect(
      container.read(appLockControllerProvider).settingsIssue,
      AppLockIssue.noBiometricHardware,
    );
    expect(container.read(appLockControllerProvider).settings.enabled, isFalse);

    await controller.retrySettingsAction();
    expect(container.read(appLockControllerProvider).settings.enabled, isTrue);
    expect(container.read(appLockControllerProvider).settingsIssue, isNull);
    expect(repository.stored.enabled, isTrue);
  });

  test('write failure keeps state unchanged and retry succeeds', () async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.addAll(<AppLockAuthResult>[
        AppLockAuthResult.authenticated,
        AppLockAuthResult.authenticated,
      ]);
    final ProviderContainer container = _container(
      repository: repository,
      authenticator: authenticator,
      clock: () => now,
    );
    final AppLockController controller = container.read(
      appLockControllerProvider.notifier,
    );
    await controller.initializeForColdStart();
    await controller.checkAvailability();

    repository.failNextWrite = true;
    await controller.setEnabled(true, reason: 'enable');
    expect(container.read(appLockControllerProvider).settings.enabled, isFalse);
    expect(
      container.read(appLockControllerProvider).settingsError,
      isA<StorageFailure>(),
    );
    expect(repository.stored.enabled, isFalse);

    await controller.retrySettingsAction();
    expect(container.read(appLockControllerProvider).settings.enabled, isTrue);
    expect(container.read(appLockControllerProvider).settingsError, isNull);
    expect(repository.stored.enabled, isTrue);
  });

  test('missing device credential disables availability without changing '
      'settings', () async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository();
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.add(AppLockAuthResult.noDeviceCredential);
    final ProviderContainer container = _container(
      repository: repository,
      authenticator: authenticator,
      clock: () => now,
    );
    final AppLockController controller = container.read(
      appLockControllerProvider.notifier,
    );
    await controller.initializeForColdStart();
    await controller.checkAvailability();
    expect(
      container.read(appLockControllerProvider).availability,
      AppLockAvailability.available,
    );

    await controller.setEnabled(true, reason: 'enable');
    expect(
      container.read(appLockControllerProvider).availability,
      AppLockAvailability.unavailable,
    );
    expect(container.read(appLockControllerProvider).settingsIssue, isNull);
    expect(container.read(appLockControllerProvider).settings.enabled, isFalse);
  });

  test(
    'timeout selection persists only while enabled and retries failures',
    () async {
      final FakeAppLockSettingsRepository repository =
          FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator();
      final ProviderContainer container = _container(
        repository: repository,
        authenticator: authenticator,
        clock: () => now,
      );
      final AppLockController controller = container.read(
        appLockControllerProvider.notifier,
      );
      await controller.initializeForColdStart();
      expect(container.read(appLockControllerProvider).locked, isTrue);

      await controller.setTimeout(AppLockTimeout.thirtySeconds);
      expect(repository.stored.timeout, AppLockTimeout.thirtySeconds);
      expect(
        container.read(appLockControllerProvider).settings.timeout,
        AppLockTimeout.thirtySeconds,
      );

      repository.failNextWrite = true;
      await controller.setTimeout(AppLockTimeout.fiveMinutes);
      expect(repository.stored.timeout, AppLockTimeout.thirtySeconds);
      expect(
        container.read(appLockControllerProvider).settings.timeout,
        AppLockTimeout.thirtySeconds,
      );
      expect(
        container.read(appLockControllerProvider).settingsError,
        isA<StorageFailure>(),
      );

      await controller.retrySettingsAction();
      expect(repository.stored.timeout, AppLockTimeout.fiveMinutes);
      expect(
        container.read(appLockControllerProvider).settings.timeout,
        AppLockTimeout.fiveMinutes,
      );
      expect(container.read(appLockControllerProvider).settingsError, isNull);
    },
  );

  test(
    'availability check exposes checking, unavailable and error states',
    () async {
      final FakeAppLockSettingsRepository repository =
          FakeAppLockSettingsRepository();
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
        ..available = false;
      final ProviderContainer container = _container(
        repository: repository,
        authenticator: authenticator,
        clock: () => now,
      );
      final AppLockController controller = container.read(
        appLockControllerProvider.notifier,
      );

      await controller.checkAvailability();
      expect(
        container.read(appLockControllerProvider).availability,
        AppLockAvailability.unavailable,
      );

      authenticator.failAvailabilityCheck = true;
      await controller.checkAvailability();
      expect(
        container.read(appLockControllerProvider).availability,
        AppLockAvailability.error,
      );

      authenticator
        ..failAvailabilityCheck = false
        ..available = true;
      await controller.checkAvailability();
      expect(
        container.read(appLockControllerProvider).availability,
        AppLockAvailability.available,
      );
    },
  );

  group('lifecycle timeout', () {
    for (final AppLockTimeout timeout in AppLockTimeout.values) {
      test('locks after ${timeout.name} and not before', () async {
        final FakeAppLockSettingsRepository repository =
            FakeAppLockSettingsRepository(
              AppLockSettings(enabled: true, timeout: timeout),
            );
        final FakeAppLockAuthenticator authenticator =
            FakeAppLockAuthenticator()
              ..queuedResults.add(AppLockAuthResult.authenticated);
        final ProviderContainer container = _container(
          repository: repository,
          authenticator: authenticator,
          clock: () => now,
        );
        final AppLockController controller = container.read(
          appLockControllerProvider.notifier,
        );
        await controller.initializeForColdStart();
        expect(await controller.unlock(reason: 'r'), isTrue);

        controller.onPaused();
        if (timeout.duration > Duration.zero) {
          now = now.add(timeout.duration - const Duration(seconds: 1));
          expect(controller.onResumed(), isFalse);
          expect(container.read(appLockControllerProvider).locked, isFalse);
          controller.onPaused();
        }
        now = now.add(timeout.duration);
        expect(controller.onResumed(), isTrue);
        expect(container.read(appLockControllerProvider).locked, isTrue);
      });
    }

    test('small background trips below timeout stay unlocked', () async {
      final FakeAppLockSettingsRepository repository =
          FakeAppLockSettingsRepository(
            const AppLockSettings(
              enabled: true,
              timeout: AppLockTimeout.thirtySeconds,
            ),
          );
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
        ..queuedResults.add(AppLockAuthResult.authenticated);
      final ProviderContainer container = _container(
        repository: repository,
        authenticator: authenticator,
        clock: () => now,
      );
      final AppLockController controller = container.read(
        appLockControllerProvider.notifier,
      );
      await controller.initializeForColdStart();
      expect(await controller.unlock(reason: 'r'), isTrue);

      controller.onPaused();
      now = now.add(const Duration(seconds: 29));
      expect(controller.onResumed(), isFalse);
      expect(container.read(appLockControllerProvider).locked, isFalse);
    });

    test('successful unlock resets the pause timestamp', () async {
      final FakeAppLockSettingsRepository repository =
          FakeAppLockSettingsRepository(
            const AppLockSettings(
              enabled: true,
              timeout: AppLockTimeout.immediate,
            ),
          );
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
        ..queuedResults.addAll(<AppLockAuthResult>[
          AppLockAuthResult.authenticated,
          AppLockAuthResult.authenticated,
        ]);
      final ProviderContainer container = _container(
        repository: repository,
        authenticator: authenticator,
        clock: () => now,
      );
      final AppLockController controller = container.read(
        appLockControllerProvider.notifier,
      );
      await controller.initializeForColdStart();
      expect(await controller.unlock(reason: 'r'), isTrue);

      controller.onPaused();
      now = now.add(const Duration(hours: 1));
      expect(controller.onResumed(), isTrue);
      expect(await controller.unlock(reason: 'r'), isTrue);
      expect(controller.onResumed(), isFalse);
      expect(container.read(appLockControllerProvider).locked, isFalse);
    });

    test('does not lock while a system surface is active', () async {
      final FakeAppLockSettingsRepository repository =
          FakeAppLockSettingsRepository(
            const AppLockSettings(
              enabled: true,
              timeout: AppLockTimeout.immediate,
            ),
          );
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
        ..queuedResults.add(AppLockAuthResult.authenticated);
      final ProviderContainer container = _container(
        repository: repository,
        authenticator: authenticator,
        clock: () => now,
      );
      final AppLockController controller = container.read(
        appLockControllerProvider.notifier,
      );
      await controller.initializeForColdStart();
      expect(await controller.unlock(reason: 'r'), isTrue);
      final SystemSurfaceGuard guard = container.read(
        systemSurfaceGuardProvider,
      );
      final Completer<void> surface = Completer<void>();
      final Future<void> active = guard.run(() => surface.future);

      controller.onPaused();
      now = now.add(const Duration(minutes: 5));
      expect(controller.onResumed(), isFalse);
      expect(container.read(appLockControllerProvider).locked, isFalse);

      surface.complete();
      await active;
      // A real background trip after the surface still locks.
      controller.onPaused();
      expect(controller.onResumed(), isTrue);
    });

    test('does not lock during an authentication dialog', () async {
      final FakeAppLockSettingsRepository repository =
          FakeAppLockSettingsRepository(
            const AppLockSettings(
              enabled: true,
              timeout: AppLockTimeout.immediate,
            ),
          );
      final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
        ..queuedResults.add(AppLockAuthResult.authenticated);
      final ProviderContainer container = _container(
        repository: repository,
        authenticator: authenticator,
        clock: () => now,
      );
      final AppLockController controller = container.read(
        appLockControllerProvider.notifier,
      );
      await controller.initializeForColdStart();
      expect(await controller.unlock(reason: 'r'), isTrue);

      final Completer<AppLockAuthResult> dialog =
          Completer<AppLockAuthResult>();
      authenticator.pendingCompleter = dialog;
      final Future<void> pending = controller.setEnabled(
        false,
        reason: 'disable',
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(appLockControllerProvider).settingsBusy, isTrue);

      controller.onPaused();
      now = now.add(const Duration(minutes: 5));
      expect(controller.onResumed(), isFalse);
      expect(container.read(appLockControllerProvider).locked, isFalse);

      dialog.complete(AppLockAuthResult.canceled);
      await pending;
      expect(container.read(appLockControllerProvider).settingsBusy, isFalse);
      expect(
        container.read(appLockControllerProvider).settings.enabled,
        isTrue,
      );
    });
  });

  test('verifyDeviceCredential checks the device credential without unlocking '
      'and resetAfterDataReset clears in-memory lock state', () async {
    final FakeAppLockSettingsRepository repository =
        FakeAppLockSettingsRepository(const AppLockSettings(enabled: true));
    final FakeAppLockAuthenticator authenticator = FakeAppLockAuthenticator()
      ..queuedResults.addAll(<AppLockAuthResult>[
        AppLockAuthResult.authenticated,
        AppLockAuthResult.authenticated,
        AppLockAuthResult.canceled,
      ]);
    final ProviderContainer container = _container(
      repository: repository,
      authenticator: authenticator,
      clock: () => now,
    );
    final AppLockController controller = container.read(
      appLockControllerProvider.notifier,
    );
    await controller.initializeForColdStart();
    await controller.unlock(reason: 'unlock');
    expect(container.read(appLockControllerProvider).locked, isFalse);

    expect(
      await controller.verifyDeviceCredential(reason: 'reset'),
      AppLockAuthResult.authenticated,
    );
    expect(authenticator.lastReason, 'reset');
    expect(container.read(appLockControllerProvider).locked, isFalse);
    expect(container.read(appLockControllerProvider).settings.enabled, isTrue);

    controller.resetAfterDataReset();
    final AppLockState resetState = container.read(appLockControllerProvider);
    expect(resetState.initialized, isFalse);
    expect(resetState.settings.enabled, isFalse);
    expect(resetState.locked, isFalse);
    expect(
      await controller.verifyDeviceCredential(reason: 'again'),
      AppLockAuthResult.canceled,
    );
  });
}
