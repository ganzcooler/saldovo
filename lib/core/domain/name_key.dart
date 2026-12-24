import 'package:unorm_dart/unorm_dart.dart' as unorm;

final RegExp _whitespace = RegExp(r'\s+');

/// Computes the canonical uniqueness key for account and category names.
///
/// NFC, trim, collapse whitespace, lowercase. SQLite's `lower()`/`NOCASE` is
/// ASCII-only and is not sufficient for German names.
String normalizeNameKey(String name) {
  return unorm.nfc(name.trim()).replaceAll(_whitespace, ' ').toLowerCase();
}

/// Sort key approximating German alphabetical order for display lists.
String germanSortKey(String value) {
  return value
      .toLowerCase()
      .replaceAll('ä', 'a')
      .replaceAll('ö', 'o')
      .replaceAll('ü', 'u')
      .replaceAll('ß', 'ss');
}

/// Compares names in German alphabetical order with a stable fallback.
int compareGermanNames(String a, String b) {
  final int byKey = germanSortKey(a).compareTo(germanSortKey(b));
  return byKey != 0 ? byKey : a.compareTo(b);
}
