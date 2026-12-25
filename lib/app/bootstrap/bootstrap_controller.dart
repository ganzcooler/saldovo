import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/database/database_providers.dart';
import '../../core/logging/app_logger.dart';
import '../../features/app_lock/presentation/app_lock_controller.dart';
import '../../features/backup/data/backup_providers.dart';
import '../../features/recurring/presentation/recurring_catchup_controller.dart';
import '../../features/settings/data/user_preferences_repository_provider.dart';
import '../../features/settings/presentation/appearance_controller.dart';
import '../../core/database/app_database.dart';
import 'bootstrap_state.dart';

part 'bootstrap_controller.g.dart';

/// Opens and migrates the database in the background and hydrates persisted
/// preferences before the shell becomes ready.
@Riverpod(keepAlive: true)
class BootstrapController extends _$BootstrapController {
  final AppLogger _logger = AppLogger('bootstrap');
  bool _onboardingCompleted = false;

  @override
  BootstrapState build() {
    ref.listen<AppLockState>(appLockControllerProvider, _handleAppLockChanged);
    Future<void>.microtask(_start);
    return const BootstrapState.starting();
  }

  Future<void> retry() => _start();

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
    } on Object {
      // Cache cleanup must never block startup.
    }
  }

  Future<void> _start() async {
    state = const BootstrapState.starting();
    AppDatabase? database;
    try {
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
    } on Object catch (error, stackTrace) {
      _logger.error('bootstrap.failed', error: error, stackTrace: stackTrace);
      if (database != null) {
        ref.read(databaseHolderProvider.notifier).clear();
        try {
          await database.close();
        } on Object {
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
