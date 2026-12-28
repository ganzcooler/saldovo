/// Installed application version metadata shared by backup export and the
/// More/Diagnostics screens.
class AppInfo {
  const AppInfo({required this.version, required this.buildNumber});

  final String version;
  final int buildNumber;
}

abstract interface class AppInfoReader {
  Future<AppInfo> read();
}
