import 'package:package_info_plus/package_info_plus.dart';

import 'app_info.dart';

class PackageInfoAppInfoReader implements AppInfoReader {
  const PackageInfoAppInfoReader();

  @override
  Future<AppInfo> read() async {
    final PackageInfo info = await PackageInfo.fromPlatform();
    return AppInfo(
      version: info.version,
      buildNumber: int.tryParse(info.buildNumber) ?? 0,
    );
  }
}
