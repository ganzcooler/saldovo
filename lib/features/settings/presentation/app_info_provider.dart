import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../backup/data/backup_providers.dart';
import '../../backup/domain/backup_app_info.dart';

part 'app_info_provider.g.dart';

/// Reads the installed app version/build for the More hub and diagnostics.
///
/// Unavailable platform information degrades to a null value so the UI can
/// show the em dash without blocking navigation.
@Riverpod(keepAlive: true)
Future<BackupAppInfo?> appInfo(Ref ref) async {
  try {
    return await ref.watch(backupAppInfoReaderProvider).read();
  } on Object {
    return null;
  }
}
