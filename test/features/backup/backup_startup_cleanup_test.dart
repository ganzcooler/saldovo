import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/app/bootstrap/bootstrap_controller.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/database/database_providers.dart';
import 'package:saldovo/features/backup/data/backup_providers.dart';
import 'package:saldovo/features/settings/data/drift_user_preferences_repository.dart';
import 'package:saldovo/features/settings/data/user_preferences_repository_provider.dart';

import '../../helpers/backup_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bootstrap cleans stale backup cache files on startup', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final FakeBackupTempStore tempStore = FakeBackupTempStore();
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        appDatabaseOpenerProvider.overrideWithValue(() async => db),
        userPreferencesRepositoryProvider.overrideWithValue(
          DriftUserPreferencesRepository(db),
        ),
        backupTempStoreProvider.overrideWithValue(tempStore),
      ],
    );
    addTearDown(container.dispose);
    container.listen(bootstrapControllerProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(tempStore.cleanupCalls, 1);
  });
}
