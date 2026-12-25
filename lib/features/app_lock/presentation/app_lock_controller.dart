import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/lifecycle/system_surface_guard.dart';
import '../../../core/logging/app_logger.dart';
import '../data/app_lock_authenticator_provider.dart';
import '../data/app_lock_settings_repository_provider.dart';
import '../domain/app_lock_authenticator.dart';
import '../domain/app_lock_settings.dart';

part 'app_lock_controller.freezed.dart';
part 'app_lock_controller.g.dart';

/// Local clock for App Lock timeout decisions; overridable in tests.
@Riverpod(keepAlive: true)
DateTime Function() appLockClock(Ref ref) => DateTime.now;

enum AppLockAvailability { unknown, checking, available, unavailable, error }

enum AppLockIssue { lockout, noDeviceCredential, noBiometricHardware, failed }

@freezed
abstract class AppLockState with _$AppLockState {
  const factory AppLockState({
    @Default(false) bool initialized,
    @Default(AppLockSettings()) AppLockSettings settings,
    @Default(false) bool locked,
    @Default(false) bool authenticating,
    AppLockIssue? lockIssue,
    @Default(AppLockAvailability.unknown) AppLockAvailability availability,
    @Default(false) bool settingsBusy,
    AppLockIssue? settingsIssue,
    @Default(false) bool timeoutSaving,
    Object? settingsError,
    Object? settingsLoadError,
  }) = _AppLockState;
}

@Riverpod(keepAlive: true)
class AppLockController extends _$AppLockController {
  final AppLogger _logger = AppLogger('app_lock');
  Future<void>? _hydrateFuture;
  Future<void> Function()? _lastSettingsAttempt;
  DateTime? _pausedAt;

  @override
  AppLockState build() => const AppLockState();

  /// Loads persisted device settings once. Safe to call from bootstrap and
  /// from the settings screen.
  Future<void> ensureInitialized() {
    return _hydrateFuture ??= _hydrate();
  }

  Future<void> _hydrate() async {
    try {
      final AppLockSettings settings = await ref
          .read(appLockSettingsRepositoryProvider)
          .read();
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(
        initialized: true,
        settings: settings,
        settingsLoadError: null,
      );
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'app_lock.settings_load_failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(settingsLoadError: error);
    }
  }

  /// Reloads settings after a load failure.
  Future<void> refreshSettings() {
    state = state.copyWith(settingsLoadError: null, initialized: false);
    final Future<void> load = _hydrate();
    _hydrateFuture = load;
    return load;
  }

  /// Applies the cold-start rule: always lock when App Lock is enabled.
  Future<bool> initializeForColdStart() async {
    if (_hydrateFuture == null) {
      await ensureInitialized();
    } else if (state.settingsLoadError != null) {
      await refreshSettings();
    } else {
      await _hydrateFuture;
    }
    final Object? loadError = state.settingsLoadError;
    if (loadError != null) {
      throw loadError;
    }
    if (!ref.mounted) {
      return false;
    }
    _pausedAt = null;
    final bool locked = state.settings.enabled;
    state = state.copyWith(
      locked: locked,
      authenticating: false,
      lockIssue: null,
    );
    return locked;
  }

  /// Checks whether the device has a configured screen lock for App Lock.
  Future<void> checkAvailability() async {
    if (state.availability == AppLockAvailability.checking) {
      return;
    }
    state = state.copyWith(availability: AppLockAvailability.checking);
    try {
      final bool available = await ref
          .read(appLockAuthenticatorProvider)
          .isDeviceLockAvailable();
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(
        availability: available
            ? AppLockAvailability.available
            : AppLockAvailability.unavailable,
      );
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'app_lock.availability_failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(availability: AppLockAvailability.error);
    }
  }

  /// Authenticates and unlocks the app. Cancellation keeps the app locked.
  Future<bool> unlock({required String reason}) async {
    if (!state.locked) {
      return true;
    }
    if (state.authenticating) {
      return false;
    }
    state = state.copyWith(authenticating: true, lockIssue: null);
    final AppLockAuthResult result = await _authenticate(reason);
    if (!ref.mounted) {
      return false;
    }
    switch (result) {
      case AppLockAuthResult.authenticated:
        _pausedAt = null;
        state = state.copyWith(
          locked: false,
          authenticating: false,
          lockIssue: null,
        );
        return true;
      case AppLockAuthResult.canceled:
        state = state.copyWith(authenticating: false, lockIssue: null);
        return false;
      case AppLockAuthResult.lockout:
        state = state.copyWith(
          authenticating: false,
          lockIssue: AppLockIssue.lockout,
        );
        return false;
      case AppLockAuthResult.noDeviceCredential:
        state = state.copyWith(
          authenticating: false,
          lockIssue: AppLockIssue.noDeviceCredential,
          availability: AppLockAvailability.unavailable,
        );
        return false;
      case AppLockAuthResult.noBiometricHardware:
        state = state.copyWith(
          authenticating: false,
          lockIssue: AppLockIssue.noBiometricHardware,
        );
        return false;
      case AppLockAuthResult.failed:
        state = state.copyWith(
          authenticating: false,
          lockIssue: AppLockIssue.failed,
        );
        return false;
    }
  }

  /// Enables or disables App Lock after a fresh device authentication.
  Future<void> setEnabled(bool enabled, {required String reason}) {
    Future<void> attempt() => _setEnabledAttempt(enabled, reason: reason);
    _lastSettingsAttempt = attempt;
    return attempt();
  }

  Future<void> _setEnabledAttempt(
    bool enabled, {
    required String reason,
  }) async {
    if (state.settingsBusy ||
        !state.initialized ||
        enabled == state.settings.enabled) {
      return;
    }
    state = state.copyWith(
      settingsBusy: true,
      settingsIssue: null,
      settingsError: null,
    );
    final AppLockAuthResult result = await _authenticate(reason);
    if (!ref.mounted) {
      return;
    }
    if (result != AppLockAuthResult.authenticated) {
      if (result == AppLockAuthResult.canceled) {
        _lastSettingsAttempt = null;
        state = state.copyWith(
          settingsBusy: false,
          settingsIssue: null,
          settingsError: null,
        );
        return;
      }
      if (result == AppLockAuthResult.noDeviceCredential) {
        _lastSettingsAttempt = null;
        state = state.copyWith(
          settingsBusy: false,
          settingsIssue: null,
          availability: AppLockAvailability.unavailable,
        );
        return;
      }
      state = state.copyWith(
        settingsBusy: false,
        settingsIssue: _issueFor(result),
      );
      return;
    }

    final AppLockSettings next = state.settings.copyWith(enabled: enabled);
    try {
      await ref.read(appLockSettingsRepositoryProvider).write(next);
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'app_lock.settings_write_failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(settingsBusy: false, settingsError: error);
      return;
    }
    if (!ref.mounted) {
      return;
    }
    _lastSettingsAttempt = null;
    _pausedAt = null;
    state = state.copyWith(
      settingsBusy: false,
      settings: next,
      settingsIssue: null,
      settingsError: null,
      availability: AppLockAvailability.available,
    );
  }

  /// Updates the background timeout. Only available while App Lock is on.
  Future<void> setTimeout(AppLockTimeout timeout) {
    Future<void> attempt() => _setTimeoutAttempt(timeout);
    _lastSettingsAttempt = attempt;
    return attempt();
  }

  Future<void> _setTimeoutAttempt(AppLockTimeout timeout) async {
    if (!state.settings.enabled || state.timeoutSaving) {
      return;
    }
    state = state.copyWith(timeoutSaving: true, settingsError: null);
    final AppLockSettings next = state.settings.copyWith(timeout: timeout);
    try {
      await ref.read(appLockSettingsRepositoryProvider).write(next);
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'app_lock.timeout_write_failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(timeoutSaving: false, settingsError: error);
      return;
    }
    if (!ref.mounted) {
      return;
    }
    _lastSettingsAttempt = null;
    state = state.copyWith(
      timeoutSaving: false,
      settings: next,
      settingsError: null,
    );
  }

  /// Retries the last failed settings action (storage or auth failure).
  Future<void> retrySettingsAction() {
    final Future<void> Function()? attempt = _lastSettingsAttempt;
    if (attempt == null) {
      return Future<void>.value();
    }
    return attempt();
  }

  /// Requests a fresh device authentication for a sensitive action such as
  /// Data Reset while App Lock is enabled. Does not change the lock state.
  Future<AppLockAuthResult> verifyDeviceCredential({required String reason}) {
    return _authenticate(reason);
  }

  /// Clears in-memory lock state after a Data Reset removed device settings.
  void resetAfterDataReset() {
    _hydrateFuture = null;
    _lastSettingsAttempt = null;
    _pausedAt = null;
    state = const AppLockState();
  }

  /// Records the pause timestamp when App Lock is enabled and no system
  /// surface or authentication dialog is active.
  void onPaused() {
    if (!state.initialized ||
        !state.settings.enabled ||
        state.locked ||
        state.authenticating ||
        state.settingsBusy) {
      return;
    }
    if (ref.read(systemSurfaceGuardProvider).isActive) {
      return;
    }
    _pausedAt = ref.read(appLockClockProvider)();
  }

  /// Locks on foreground if the timeout elapsed. Returns whether the app is
  /// currently locked afterwards.
  bool onResumed() {
    if (!state.settings.enabled) {
      return false;
    }
    if (state.locked) {
      return true;
    }
    if (state.authenticating || ref.read(systemSurfaceGuardProvider).isActive) {
      _pausedAt = null;
      return false;
    }
    final DateTime? pausedAt = _pausedAt;
    if (pausedAt == null) {
      return false;
    }
    _pausedAt = null;
    final DateTime now = ref.read(appLockClockProvider)();
    final Duration elapsed = now.difference(pausedAt);
    if (elapsed >= state.settings.timeout.duration) {
      state = state.copyWith(locked: true, lockIssue: null);
      return true;
    }
    return false;
  }

  Future<AppLockAuthResult> _authenticate(String reason) async {
    final SystemSurfaceGuard guard = ref.read(systemSurfaceGuardProvider);
    try {
      return await guard.run(
        () =>
            ref.read(appLockAuthenticatorProvider).authenticate(reason: reason),
      );
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'app_lock.authenticate_failed',
        error: error,
        stackTrace: stackTrace,
      );
      return AppLockAuthResult.failed;
    }
  }

  AppLockIssue _issueFor(AppLockAuthResult result) {
    return switch (result) {
      AppLockAuthResult.lockout => AppLockIssue.lockout,
      AppLockAuthResult.noDeviceCredential => AppLockIssue.noDeviceCredential,
      AppLockAuthResult.noBiometricHardware => AppLockIssue.noBiometricHardware,
      AppLockAuthResult.failed => AppLockIssue.failed,
      AppLockAuthResult.authenticated => AppLockIssue.failed,
      AppLockAuthResult.canceled => AppLockIssue.failed,
    };
  }
}
