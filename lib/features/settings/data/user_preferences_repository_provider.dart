import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_providers.dart';
import '../domain/user_preferences_repository.dart';
import 'drift_user_preferences_repository.dart';

part 'user_preferences_repository_provider.g.dart';

@Riverpod(keepAlive: true)
UserPreferencesRepository userPreferencesRepository(Ref ref) {
  return DriftUserPreferencesRepository(ref.watch(appDatabaseProvider));
}
