/// Opens Android system settings relevant to the device lock.
abstract interface class SystemSettingsLauncher {
  Future<void> openSecuritySettings();
}
