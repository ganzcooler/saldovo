import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/settings/data/user_preferences_repository_provider.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';
import 'package:saldovo/features/settings/domain/user_preferences_repository.dart';
import 'package:saldovo/features/settings/presentation/appearance_controller.dart';

class GatedPreferencesRepository implements UserPreferencesRepository {
  GatedPreferencesRepository([this.stored = const UserPreferences()]);

  UserPreferences stored;
  bool failNextTheme = false;
  bool failNextText = false;
  Completer<void>? nextThemeGate;
  Completer<void>? nextTextGate;
  int themeWrites = 0;
  int textWrites = 0;

  @override
  Future<UserPreferences> get() async => stored;

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    stored = stored.copyWith(onboardingCompleted: completed);
  }

  @override
  Future<void> setTextScale(double scale) async {
    textWrites++;
    final Completer<void>? gate = nextTextGate;
    nextTextGate = null;
    if (gate != null) {
      await gate.future;
    }
    if (failNextText) {
      failNextText = false;
      throw const StorageFailure();
    }
    stored = stored.copyWith(textScale: scale);
  }

  @override
  Future<void> setThemeMode(AppThemeMode mode) async {
    themeWrites++;
    final Completer<void>? gate = nextThemeGate;
    nextThemeGate = null;
    if (gate != null) {
      await gate.future;
    }
    if (failNextTheme) {
      failNextTheme = false;
      throw const StorageFailure();
    }
    stored = stored.copyWith(themeMode: mode);
  }
}

void main() {
  late GatedPreferencesRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = GatedPreferencesRepository();
    container = ProviderContainer(
      overrides: <Override>[
        userPreferencesRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
  });

  test(
    'superseded same-field failure does not leave stale optimistic state',
    () async {
      final Completer<void> gate = Completer<void>();
      repo
        ..nextThemeGate = gate
        ..failNextTheme = true;
      final AppearanceController controller = container.read(
        appearanceControllerProvider.notifier,
      );

      final Future<void> first = controller.setThemeMode(AppThemeMode.light);
      await Future<void>.delayed(Duration.zero);
      final Future<void> second = controller.setThemeMode(AppThemeMode.dark);
      gate.complete();
      await Future.wait(<Future<void>>[first, second]);

      expect(repo.themeWrites, 2);
      expect(repo.stored.themeMode, AppThemeMode.dark);
      final AppearanceState state = container.read(
        appearanceControllerProvider,
      );
      expect(state.themeMode, AppThemeMode.dark);
      expect(state.writeError, isNull);
    },
  );

  test(
    'failure of one field reverts it while another field still persists',
    () async {
      final Completer<void> gate = Completer<void>();
      repo
        ..nextThemeGate = gate
        ..failNextTheme = true;
      final AppearanceController controller = container.read(
        appearanceControllerProvider.notifier,
      );

      final Future<void> themeWrite = controller.setThemeMode(
        AppThemeMode.light,
      );
      await Future<void>.delayed(Duration.zero);
      final Future<void> textWrite = controller.setTextScale(mediumTextScale);
      gate.complete();
      await Future.wait(<Future<void>>[themeWrite, textWrite]);

      AppearanceState state = container.read(appearanceControllerProvider);
      expect(state.themeMode, AppThemeMode.system);
      expect(state.textScale, mediumTextScale);
      expect(state.writeError, isA<StorageFailure>());
      expect(repo.stored.themeMode, AppThemeMode.system);
      expect(repo.stored.textScale, mediumTextScale);

      await controller.retry();
      state = container.read(appearanceControllerProvider);
      expect(state.themeMode, AppThemeMode.light);
      expect(state.textScale, mediumTextScale);
      expect(state.writeError, isNull);
      expect(repo.stored.themeMode, AppThemeMode.light);
    },
  );

  test(
    'hydrate invalidates pending writes and resets persisted state',
    () async {
      final Completer<void> gate = Completer<void>();
      repo.nextThemeGate = gate;
      final AppearanceController controller = container.read(
        appearanceControllerProvider.notifier,
      );
      final Future<void> pending = controller.setThemeMode(AppThemeMode.dark);
      await Future<void>.delayed(Duration.zero);
      controller.hydrateFrom(
        const UserPreferences(
          themeMode: AppThemeMode.light,
          textScale: largeTextScale,
        ),
      );
      gate.complete();
      await pending;

      expect(repo.themeWrites, 1);
      final AppearanceState state = container.read(
        appearanceControllerProvider,
      );
      expect(state.themeMode, AppThemeMode.light);
      expect(state.textScale, largeTextScale);
    },
  );
}
