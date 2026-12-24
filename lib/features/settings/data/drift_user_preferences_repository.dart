import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/storage_guard.dart';
import '../domain/user_preferences.dart';
import '../domain/user_preferences_repository.dart';
import 'mappers/user_preferences_mapper.dart';

class DriftUserPreferencesRepository implements UserPreferencesRepository {
  DriftUserPreferencesRepository(this._db);

  final AppDatabase _db;

  Future<void> _ensureRow() async {
    await _db
        .into(_db.userPreferencesTable)
        .insert(
          const UserPreferencesTableCompanion(id: Value(1)),
          mode: InsertMode.insertOrIgnore,
        );
  }

  @override
  Future<UserPreferences> get() {
    return guardStorage(() async {
      await _ensureRow();
      final UserPreferencesRow row = await (_db.select(
        _db.userPreferencesTable,
      )..where((UserPreferencesTable p) => p.id.equals(1))).getSingle();
      return row.toDomain();
    });
  }

  @override
  Future<void> setThemeMode(AppThemeMode mode) {
    return guardStorage(() async {
      await _ensureRow();
      await (_db.update(_db.userPreferencesTable)
            ..where((UserPreferencesTable p) => p.id.equals(1)))
          .write(UserPreferencesTableCompanion(themeMode: Value(mode.name)));
    });
  }

  @override
  Future<void> setTextScale(double scale) async {
    if (!allowedTextScales.contains(scale)) {
      throw const ValidationFailure(field: 'textScale');
    }
    await guardStorage(() async {
      await _ensureRow();
      await (_db.update(_db.userPreferencesTable)
            ..where((UserPreferencesTable p) => p.id.equals(1)))
          .write(UserPreferencesTableCompanion(textScale: Value(scale)));
    });
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) {
    return guardStorage(() async {
      await _ensureRow();
      await (_db.update(
        _db.userPreferencesTable,
      )..where((UserPreferencesTable p) => p.id.equals(1))).write(
        UserPreferencesTableCompanion(onboardingCompleted: Value(completed)),
      );
    });
  }
}
