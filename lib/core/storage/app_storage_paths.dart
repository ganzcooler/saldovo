import 'package:path/path.dart' as p;

/// Shared on-device storage locations used across features.
abstract final class AppStoragePaths {
  static const String logsDirectoryName = 'logs';
  static const String backupCacheDirectoryName = 'backups';
  static const String sharedCacheDirectoryName = 'share_plus';
  static const String diagnosticsExportPrefix = 'saldovo-diagnostics-';
}

/// File layout of the live database and restore staging artifacts.
class RestorePaths {
  const RestorePaths({
    required this.live,
    required this.staged,
    required this.backup,
    required this.journal,
  });

  final String live;
  final String staged;
  final String backup;
  final String journal;

  static RestorePaths inDirectory(String directory) {
    return RestorePaths(
      live: p.join(directory, 'saldovo.sqlite'),
      staged: p.join(directory, 'saldovo.restore.sqlite'),
      backup: p.join(directory, 'saldovo.pre-restore.sqlite'),
      journal: p.join(directory, 'restore.journal'),
    );
  }

  static const List<String> sidecarSuffixes = <String>['-wal', '-shm'];

  static List<String> sidecars(String databasePath) => <String>[
    for (final String suffix in sidecarSuffixes) '$databasePath$suffix',
  ];
}
