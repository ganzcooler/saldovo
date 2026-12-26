import '../../../core/app_info/app_info.dart';
import '../../../core/l10n/l10n.dart';

/// User-facing version text shared by the More and Diagnostics screens.
String appVersionText(AppLocalizations l10n, AppInfo? info) {
  if (info == null || info.version.trim().isEmpty) {
    return l10n.diagnosticsUnavailable;
  }
  return info.version;
}

/// User-facing build number text shared by the More and Diagnostics screens.
String appBuildText(AppLocalizations l10n, AppInfo? info) {
  if (info == null) {
    return l10n.diagnosticsUnavailable;
  }
  return '${info.buildNumber}';
}

/// Combined version/build text for the More hub.
String appVersionBuildText(AppLocalizations l10n, AppInfo? info) {
  if (info == null || info.version.trim().isEmpty) {
    return l10n.moreVersionValue;
  }
  return l10n.moreVersionBuildValue(info.version, info.buildNumber);
}
