import '../../../core/l10n/l10n.dart';
import 'app_lock_controller.dart';

String appLockIssueMessage(AppLockIssue issue, AppLocalizations l10n) {
  return switch (issue) {
    AppLockIssue.lockout => l10n.appLockLockoutMessage,
    AppLockIssue.noDeviceCredential => l10n.appLockNoDeviceCredentialMessage,
    AppLockIssue.noBiometricHardware => l10n.appLockNoBiometricHardwareMessage,
    AppLockIssue.failed => l10n.appLockAuthFailedMessage,
  };
}

String appLockSettingsIssueMessage(AppLockIssue issue, AppLocalizations l10n) {
  return switch (issue) {
    AppLockIssue.lockout => l10n.appLockLockoutMessage,
    AppLockIssue.noDeviceCredential => l10n.appLockNoDeviceCredentialMessage,
    AppLockIssue.noBiometricHardware => l10n.appLockNoBiometricHardwareMessage,
    AppLockIssue.failed => l10n.appLockSettingsAuthFailedMessage,
  };
}

bool appLockIssueNeedsDeviceFallback(AppLockIssue issue) {
  return issue == AppLockIssue.lockout ||
      issue == AppLockIssue.noBiometricHardware;
}
