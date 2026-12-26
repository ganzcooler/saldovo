import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_providers.dart';
import '../../accounts/data/account_repository_provider.dart';
import '../../categories/data/category_repository_provider.dart';
import '../../settings/data/user_preferences_repository_provider.dart';
import '../domain/onboarding_repository.dart';
import 'drift_onboarding_repository.dart';

part 'onboarding_repository_provider.g.dart';

@Riverpod(keepAlive: true)
OnboardingRepository onboardingRepository(Ref ref) {
  return DriftOnboardingRepository(
    ref.watch(appDatabaseProvider),
    accounts: ref.watch(accountRepositoryProvider),
    categories: ref.watch(categoryRepositoryProvider),
    preferences: ref.watch(userPreferencesRepositoryProvider),
  );
}
