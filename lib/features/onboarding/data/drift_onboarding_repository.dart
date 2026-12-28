import '../../../core/database/app_database.dart';
import '../../../core/errors/storage_guard.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../accounts/data/drift_account_repository.dart';
import '../../accounts/domain/account_opening.dart';
import '../../accounts/domain/account_repository.dart';
import '../../categories/data/drift_category_repository.dart';
import '../../categories/domain/category.dart';
import '../../categories/domain/category_palette.dart';
import '../../categories/domain/category_repository.dart';
import '../../categories/domain/default_categories.dart';
import '../../settings/data/drift_user_preferences_repository.dart';
import '../../settings/domain/user_preferences_repository.dart';
import '../domain/onboarding_repository.dart';

class DriftOnboardingRepository implements OnboardingRepository {
  DriftOnboardingRepository(
    this._db, {
    AccountRepository? accounts,
    CategoryRepository? categories,
    UserPreferencesRepository? preferences,
  }) : _accounts = accounts ?? DriftAccountRepository(_db),
       _categories = categories ?? DriftCategoryRepository(_db),
       _preferences = preferences ?? DriftUserPreferencesRepository(_db);

  final AppDatabase _db;
  final AccountRepository _accounts;
  final CategoryRepository _categories;
  final UserPreferencesRepository _preferences;

  /// Returns true when onboarding is still open and must be completed.
  Future<bool> _isOnboardingOpen() async {
    final preferences = await _preferences.get();
    return !preferences.onboardingCompleted;
  }

  Future<void> _seedDefaultCategories() async {
    for (int index = 0; index < defaultCategoryTemplates.length; index++) {
      final DefaultCategoryTemplate template = defaultCategoryTemplates[index];
      final Category category = Category(
        id: generateUuidV7(),
        name: template.name,
        icon: template.icon,
        color: CategoryPalette.colorAt(index),
      );
      await _categories.insert(category);
    }
  }

  @override
  Future<void> completeWithAccount(AccountOpening opening) {
    return guardStorage(
      () => _db.transaction(() async {
        if (!await _isOnboardingOpen()) {
          return;
        }
        await _accounts.createWithOpeningBalance(opening);
        await _seedDefaultCategories();
        await _preferences.setOnboardingCompleted(true);
      }),
    );
  }

  @override
  Future<void> completeWithoutAccount() {
    return guardStorage(
      () => _db.transaction(() async {
        if (!await _isOnboardingOpen()) {
          return;
        }
        await _seedDefaultCategories();
        await _preferences.setOnboardingCompleted(true);
      }),
    );
  }
}
