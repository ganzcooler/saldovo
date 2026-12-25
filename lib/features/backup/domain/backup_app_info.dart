class BackupAppInfo {
  const BackupAppInfo({required this.version, required this.buildNumber});

  final String version;
  final int buildNumber;
}

abstract interface class BackupAppInfoReader {
  Future<BackupAppInfo> read();
}
