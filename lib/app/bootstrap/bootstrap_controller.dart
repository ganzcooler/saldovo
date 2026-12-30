import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/database/database_providers.dart';
import '../../core/logging/app_logger.dart';
import '../../features/app_lock/presentation/app_lock_controller.dart';
import '../../features/backup/data/backup_providers.dart';
import '../../features/backup/domain/backup_restore_models.dart';
import '../../features/data_reset/data/data_reset_providers.dart';
import '../../features/recurring/presentation/recurring_catchup_controller.dart';
import '../../features/settings/data/user_preferences_repository_provider.dart';
import '../../features/settings/presentation/appearance_controller.dart';
import '../../features/transactions/presentation/ledger_refresh.dart';
import '../../features/accounts/presentation/account_queries.dart';
import '../../features/categories/presentation/category_queries.dart';
import '../../core/database/app_database.dart';
import 'bootstrap_state.dart';

part 'bootstrap_controller.g.dart';

/// Opens and migrates the database in the background and hydrates persisted
/// preferences before the shell becomes ready.
@Riverpod(keepAlive: true)
class BootstrapController extends _$BootstrapController {
  final AppLogger _logger = AppLogger('bootstrap');
  bool _onboardingCompleted = false;
  bool _resetting = false;

  @override
  BootstrapState build() {
    ref.listen<AppLockState>(appLockControllerProvider, _handleAppLockChanged);
    Future<void>.microtask(_start);
    return const BootstrapState.starting();
  }

  Future<void> retry() => _start();

  /// Starts the Data Reset from the settings warning screen.
  Future<void> startDataReset() => _performDataReset();

  /// Retries continuation of an interrupted or failed Data Reset.
  Future<void> retryDataReset() => _performDataReset();

  /// Switches the ready app from onboarding to the shell after completion.
  void markOnboardingCompleted() {
    if (state.isReady && !state.onboardingCompleted) {
      _onboardingCompleted = true;
      state = const BootstrapState.ready(onboardingCompleted: true);
    }
  }

  Future<void> _catchUpRecurring() async {
    if (!ref.mounted) {
      return;
    }
    await ref.read(recurringCatchUpControllerProvider.notifier).catchUp();
  }

  void _handleAppLockChanged(AppLockState? previous, AppLockState next) {
    final bool wasLocked = previous?.locked ?? false;
    if (!wasLocked && next.locked) {
      if (state.stage == BootstrapStage.ready) {
        state = const BootstrapState.locked(awaitingUnlock: true);
      }
      return;
    }
    if (wasLocked && !next.locked) {
      if (state.stage == BootstrapStage.locked && state.awaitingUnlock) {
        state = BootstrapState.ready(onboardingCompleted: _onboardingCompleted);
        unawaited(_catchUpRecurring());
      } else if (state.stage == BootstrapStage.ready) {
        unawaited(_catchUpRecurring());
      }
    }
  }

  Future<void> _cleanupStaleBackupTemp() async {
    try {
      await ref.read(backupTempStoreProvider).cleanupStale();
    } on Exception {
      // Cache cleanup must never block startup.
    }
  }

  /// Refreshes app state after a successful backup restore attached a new
  /// database: persist onboarding completion, hydrate preferences, bump
  /// cached ledger state and run recurring catch-up.
  Future<void> completeRestore() async {
    if (!ref.mounted) {
      return;
    }
    try {
      final preferences = await ref
          .read(userPreferencesRepositoryProvider)
          .get();
      if (!ref.mounted) {
        return;
      }
      if (!preferences.onboardingCompleted) {
        try {
          await ref
              .read(userPreferencesRepositoryProvider)
              .setOnboardingCompleted(true);
        } on Exception catch (error, stackTrace) {
          _logger.warning(
            'bootstrap.restore_onboarding_mark_failed',
            error: error,
            stackTrace: stackTrace,
          );
        }
        if (!ref.mounted) {
          return;
        }
      }
      ref.read(appearanceControllerProvider.notifier).hydrateFrom(preferences);
      _onboardingCompleted = true;
      state = const BootstrapState.ready(onboardingCompleted: true);
      refreshLedgerAfterMutationRef(ref);
      ref.invalidate(allAccountsProvider);
      ref.invalidate(allCategoriesProvider);
      unawaited(_catchUpRecurring());
    } on Exception catch (error, stackTrace) {
      _logger.warning(
        'bootstrap.restore_refresh_failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (ref.mounted) {
        _onboardingCompleted = true;
        state = const BootstrapState.ready(onboardingCompleted: true);
        unawaited(_catchUpRecurring());
      }
    }
  }

  /// Retries journal recovery after an in-app rollback failure and refreshes
  /// the app with the recovered database.
  Future<void> retryRestoreRecovery() async {
    await ref.read(backupRestoreRecoveryProvider).recoverIfNeeded();
    final AppDatabase database = await ref.read(appDatabaseOpenerProvider)();
    await database.ensureReady();
    if (!ref.mounted) {
      await database.close();
      return;
    }
    ref.read(databaseHolderProvider.notifier).attach(database);
    await completeRestore();
  }

  Future<void> _start() async {
    state = const BootstrapState.starting();
    if (_resetting) {
      return;
    }
    final bool resetPending;
    try {
      resetPending = await ref.read(dataResetStoreProvider).isPending();
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'bootstrap.reset_marker_read_failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (ref.mounted) {
        state = BootstrapState.failure(error);
      }
      return;
    }
    if (!ref.mounted) {
      return;
    }
    if (resetPending) {
      await _performDataReset();
      return;
    }
    await _startNormally();
  }

  Future<void> _performDataReset() async {
    if (_resetting) {
      return;
    }
    _resetting = true;
    state = const BootstrapState.resetting();
    AppDatabase? fresh;
    try {
      fresh = await ref.read(dataResetRunnerProvider).reset();
      if (!ref.mounted) {
        await fresh.close();
        return;
      }
      ref.read(databaseHolderProvider.notifier).attach(fresh);
      fresh = null;
      ref.read(appLockControllerProvider.notifier).resetAfterDataReset();
      _onboardingCompleted = false;
      ref.invalidate(lastBackupAtProvider);
      ref.invalidate(allAccountsProvider);
      ref.invalidate(allCategoriesProvider);
      refreshLedgerAfterMutationRef(ref);
      final preferences = await ref
          .read(userPreferencesRepositoryProvider)
          .get();
      if (!ref.mounted) {
        return;
      }
      ref.read(appearanceControllerProvider.notifier).hydrateFrom(preferences);
      _onboardingCompleted = preferences.onboardingCompleted;
      state = BootstrapState.ready(
        onboardingCompleted: preferences.onboardingCompleted,
      );
    } on Exception catch (error, stackTrace) {
      if (fresh != null) {
        try {
          await fresh.close();
        } on Exception {
          // Keep the original reset failure.
        }
      }
      _logger.error(
        'bootstrap.data_reset_failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (ref.mounted) {
        state = BootstrapState.resetFailure(error);
      }
    } finally {
      _resetting = false;
    }
  }

  Future<void> _startNormally() async {
    AppDatabase? database;
    try {
      try {
        await ref.read(backupRestoreRecoveryProvider).recoverIfNeeded();
      } on RestoreRecoveryFailure catch (error, stackTrace) {
        _logger.error(
          'bootstrap.restore_recovery_failed',
          error: error,
          stackTrace: stackTrace,
        );
        if (ref.mounted) {
          state = BootstrapState.emergency(error);
        }
        return;
      } on Exception catch (error, stackTrace) {
        _logger.error(
          'bootstrap.restore_recovery_failed',
          error: error,
          stackTrace: stackTrace,
        );
        if (ref.mounted) {
          state = BootstrapState.emergency(error);
        }
        return;
      }
      unawaited(_cleanupStaleBackupTemp());
      database = await ref.read(appDatabaseOpenerProvider)();
      await database.ensureReady();
      if (!ref.mounted) {
        await database.close();
        return;
      }
      ref.read(databaseHolderProvider.notifier).attach(database);
      state = const BootstrapState.locked();
      final preferences = await ref
          .read(userPreferencesRepositoryProvider)
          .get();
      if (!ref.mounted) {
        return;
      }
      ref.read(appearanceControllerProvider.notifier).hydrateFrom(preferences);
      final bool locked = await ref
          .read(appLockControllerProvider.notifier)
          .initializeForColdStart();
      if (!ref.mounted) {
        return;
      }
      _onboardingCompleted = preferences.onboardingCompleted;
      if (locked) {
        state = const BootstrapState.locked(awaitingUnlock: true);
        return;
      }
      state = BootstrapState.ready(
        onboardingCompleted: preferences.onboardingCompleted,
      );
      unawaited(_catchUpRecurring());
    } on Exception catch (error, stackTrace) {
      _logger.error('bootstrap.failed', error: error, stackTrace: stackTrace);
      if (database != null) {
        ref.read(databaseHolderProvider.notifier).clear();
        try {
          await database.close();
        } on Exception {
          // The original failure is the meaningful diagnostic.
        }
      }
      if (!ref.mounted) {
        return;
      }
      state = BootstrapState.failure(error);
    }
  }
}
