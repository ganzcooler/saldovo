import 'dart:async';

import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_authenticator.dart';
import 'package:saldovo/features/app_lock/domain/app_lock_settings.dart';
import 'package:saldovo/features/app_lock/domain/system_settings_launcher.dart';

class FakeAppLockSettingsRepository implements AppLockSettingsRepository {
  FakeAppLockSettingsRepository([this.stored = const AppLockSettings()]);

  AppLockSettings stored;
  bool failNextRead = false;
  bool failNextWrite = false;
  int reads = 0;
  int writes = 0;

  @override
  Future<AppLockSettings> read() async {
    reads++;
    if (failNextRead) {
      failNextRead = false;
      throw const StorageFailure();
    }
    return stored;
  }

  @override
  Future<void> write(AppLockSettings settings) async {
    writes++;
    if (failNextWrite) {
      failNextWrite = false;
      throw const StorageFailure();
    }
    stored = settings;
  }
}

class FakeSystemSettingsLauncher implements SystemSettingsLauncher {
  int calls = 0;
  bool failNext = false;

  @override
  Future<void> openSecuritySettings() async {
    calls++;
    if (failNext) {
      failNext = false;
      throw StateError('security settings unavailable');
    }
  }
}

class FakeAppLockAuthenticator implements AppLockAuthenticator {
  bool available = true;
  bool failAvailabilityCheck = false;
  AppLockAuthResult defaultResult = AppLockAuthResult.canceled;
  final List<AppLockAuthResult> queuedResults = <AppLockAuthResult>[];
  Completer<AppLockAuthResult>? pendingCompleter;
  Completer<bool>? pendingAvailabilityCompleter;
  int availabilityChecks = 0;
  int authenticateCalls = 0;
  String? lastReason;

  @override
  Future<bool> isDeviceLockAvailable() async {
    availabilityChecks++;
    if (failAvailabilityCheck) {
      throw StateError('availability unavailable');
    }
    final Completer<bool>? pending = pendingAvailabilityCompleter;
    if (pending != null) {
      pendingAvailabilityCompleter = null;
      return pending.future;
    }
    return available;
  }

  @override
  Future<AppLockAuthResult> authenticate({required String reason}) async {
    authenticateCalls++;
    lastReason = reason;
    final Completer<AppLockAuthResult>? pending = pendingCompleter;
    if (pending != null) {
      pendingCompleter = null;
      return pending.future;
    }
    if (queuedResults.isNotEmpty) {
      return queuedResults.removeAt(0);
    }
    return defaultResult;
  }
}
