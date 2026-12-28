import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/system_settings_launcher.dart';
import 'android_system_settings_launcher.dart';

part 'system_settings_launcher_provider.g.dart';

@Riverpod(keepAlive: true)
SystemSettingsLauncher systemSettingsLauncher(Ref ref) {
  return const AndroidSystemSettingsLauncher();
}
