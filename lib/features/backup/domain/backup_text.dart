import 'package:unorm_dart/unorm_dart.dart' as unorm;

/// Canonical passphrase form used for key derivation, confirmation and checks.
///
/// Never trims: leading and trailing spaces are part of the passphrase.
String normalizeBackupPassphrase(String raw) => unorm.nfc(raw);
