import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/name_key.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../accounts/data/account_opening_writer.dart';
import '../../accounts/domain/account_opening.dart';
import '../../categories/data/mappers/category_mapper.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_palette.dart';
import '../../categories/domain/category_validation.dart';
import '../../categories/domain/default_categories.dart';
import '../domain/onboarding_repository.dart';

class DriftOnboardingRepository implements OnboardingRepository {
  DriftOnboardingRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  Future<void> _ensurePreferencesRow() async {
    await _db
        .into(_db.userPreferencesTable)
        .insert(
          const UserPreferencesTableCompanion(id: Value(1)),
          mode: InsertMode.insertOrIgnore,
        );
  }

  /// Returns true when onboarding is still open and must be completed.
  Future<bool> _claimOnboarding() async {
    await _ensurePreferencesRow();
    final UserPreferencesRow preferences = await (_db.select(
      _db.userPreferencesTable,
    )..where((UserPreferencesTable row) => row.id.equals(1))).getSingle();
    return !preferences.onboardingCompleted;
  }

  Future<void> _seedDefaultCategories() async {
    for (int index = 0; index < defaultCategoryTemplates.length; index++) {
      final DefaultCategoryTemplate template = defaultCategoryTemplates[index];
      final Category category = normalizeAndValidateCategory(
        Category(
          id: generateUuidV7(),
          name: template.name,
          icon: template.icon,
          color: CategoryPalette.colorAt(index),
        ),
      );
      await _db
          .into(_db.categories)
          .insert(
            category.toCompanion(nameKey: normalizeNameKey(category.name)),
          );
    }
  }

  Future<void> _markCompleted() async {
    await (_db.update(
      _db.userPreferencesTable,
    )..where((UserPreferencesTable row) => row.id.equals(1))).write(
      const UserPreferencesTableCompanion(onboardingCompleted: Value(true)),
    );
  }

  @override
  Future<void> completeWithAccount(AccountOpening opening) {
    return guardStorage(
      () => _db.transaction(() async {
        if (!await _claimOnboarding()) {
          return;
        }
        await writeNewAccount(db: _db, opening: opening, now: _now());
        await _seedDefaultCategories();
        await _markCompleted();
      }),
    );
  }

  @override
  Future<void> completeWithoutAccount() {
    return guardStorage(
      () => _db.transaction(() async {
        if (!await _claimOnboarding()) {
          return;
        }
        await _seedDefaultCategories();
        await _markCompleted();
      }),
    );
  }
}
