import 'package:unorm_dart/unorm_dart.dart' as unorm;

final RegExp _whitespace = RegExp(r'\s+');

/// Computes the canonical uniqueness key for account and category names.
///
/// NFC, trim, collapse whitespace, lowercase. SQLite's `lower()`/`NOCASE` is
/// ASCII-only and is not sufficient for German names.
String normalizeNameKey(String name) {
  return unorm.nfc(name.trim()).replaceAll(_whitespace, ' ').toLowerCase();
}
