import 'package:flutter/services.dart';

import '../domain/system_settings_launcher.dart';

/// Opens Android's security settings screen via the platform channel.
class AndroidSystemSettingsLauncher implements SystemSettingsLauncher {
  const AndroidSystemSettingsLauncher();

  static const MethodChannel channel = MethodChannel(
    'de.saldovo.app/system_settings',
  );

  @override
  Future<void> openSecuritySettings() {
    return channel.invokeMethod<void>('openSecuritySettings');
  }
}
