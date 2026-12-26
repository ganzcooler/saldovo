import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../domain/data_reset_store.dart';
import 'data_reset_service.dart';
import 'device_data_reset_store.dart';

part 'data_reset_providers.g.dart';

@Riverpod(keepAlive: true)
DataResetStore dataResetStore(Ref ref) {
  return DeviceDataResetStore();
}

@Riverpod(keepAlive: true)
DataResetRunner dataResetRunner(Ref ref) {
  return DataResetService(
    store: ref.watch(dataResetStoreProvider),
    closeLiveDatabase: () async {
      final AppDatabase? database = ref.read(databaseHolderProvider);
      if (database == null) {
        return;
      }
      ref.read(databaseHolderProvider.notifier).clear();
      await database.close();
    },
    openFreshDatabase: () => ref.read(appDatabaseOpenerProvider)(),
  );
}
