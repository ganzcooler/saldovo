import 'package:package_info_plus/package_info_plus.dart';

import '../domain/backup_app_info.dart';

class PackageInfoBackupAppInfoReader implements BackupAppInfoReader {
  const PackageInfoBackupAppInfoReader();

  @override
  Future<BackupAppInfo> read() async {
    final PackageInfo info = await PackageInfo.fromPlatform();
    return BackupAppInfo(
      version: info.version,
      buildNumber: int.tryParse(info.buildNumber) ?? 0,
    );
  }
}
