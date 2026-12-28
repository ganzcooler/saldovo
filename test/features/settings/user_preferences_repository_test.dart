import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/domain/user_preferences.dart';

void main() {
  test('lazy row defaults and updates persist', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final DriftUserPreferencesRepository repo = DriftUserPreferencesRepository(
      db,
    );

    expect(
      await repo.get(),
      const UserPreferences(
        themeMode: AppThemeMode.system,
        textScale: minTextScale,
        onboardingCompleted: false,
      ),
    );
    await repo.setThemeMode(AppThemeMode.dark);
    await repo.setTextScale(mediumTextScale);
    await repo.setOnboardingCompleted(true);
    expect(
      await repo.get(),
      const UserPreferences(
        themeMode: AppThemeMode.dark,
        textScale: mediumTextScale,
        onboardingCompleted: true,
      ),
    );
    await expectLater(
      repo.setTextScale(1.5),
      throwsA(isA<ValidationFailure>()),
    );
    expect((await repo.get()).textScale, mediumTextScale);
  });

  test('preferences survive closing and reopening the database file', () async {
    final Directory temp = await Directory.systemTemp.createTemp(
      'saldovo-prefs-',
    );
    addTearDown(() async {
      if (await temp.exists()) {
        await temp.delete(recursive: true);
      }
    });
    final File file = File(p.join(temp.path, 'saldovo.sqlite'));

    final AppDatabase first = AppDatabase.open(file);
    await DriftUserPreferencesRepository(first)
        .setThemeMode(AppThemeMode.light);
    await DriftUserPreferencesRepository(first).setTextScale(largeTextScale);
    await first.close();

    final AppDatabase second = AppDatabase.open(file);
    addTearDown(second.close);
    final UserPreferences loaded = await DriftUserPreferencesRepository(second)
        .get();
    expect(loaded.themeMode, AppThemeMode.light);
    expect(loaded.textScale, largeTextScale);
    expect(loaded.onboardingCompleted, isFalse);
  });
}
