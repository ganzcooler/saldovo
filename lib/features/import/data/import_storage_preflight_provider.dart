import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/import_storage_preflight.dart';
import 'import_storage_preflight.dart';

part 'import_storage_preflight_provider.g.dart';

@Riverpod(keepAlive: true)
ImportStoragePreflight importStoragePreflight(Ref ref) {
  return const DeviceImportStoragePreflight();
}
