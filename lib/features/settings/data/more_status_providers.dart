import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../backup/data/backup_providers.dart';

part 'more_status_providers.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

/// Last explicit backup timestamp shown on the More hub.
///
/// Kept behind the settings data layer so presentation does not import the
/// backup feature's data providers directly; invalidation of [lastBackupAt]
/// propagates here automatically.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<DateTime?> moreLastBackupAt(Ref ref) {
  return ref.watch(lastBackupAtProvider.future);
}
