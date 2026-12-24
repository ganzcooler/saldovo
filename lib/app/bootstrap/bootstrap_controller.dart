import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/database/database_providers.dart';
import '../../core/logging/app_logger.dart';
import '../../core/time/wall_clock.dart';
import '../../features/recurring/data/recurring_repository_provider.dart';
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

  @override
  BootstrapState build() {
    Future<void>.microtask(_start);
    return const BootstrapState.starting();
  }

  Future<void> retry() => _start();

  /// Switches the ready app from onboarding to the shell after completion.
  void markOnboardingCompleted() {
    if (state.isReady && !state.onboardingCompleted) {
      state = const BootstrapState.ready(onboardingCompleted: true);
    }
  }

  Future<void> _catchUpRecurring() async {
    if (!ref.mounted) {
      return;
    }
    try {
      await ref
          .read(recurringRepositoryProvider)
          .catchUpDue(today: WallClock.formatDate(DateTime.now()));
    } on Object catch (error, stackTrace) {
      _logger.warning(
        'bootstrap.recurring_catchup_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _start() async {
    state = const BootstrapState.starting();
    AppDatabase? database;
    try {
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
