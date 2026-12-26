import 'package:unorm_dart/unorm_dart.dart' as unorm;

final RegExp _whitespace = RegExp(r'[\s\u00A0\u202F]+');
final RegExp _control = RegExp(
  r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F-\u009F]',
);
final RegExp _punctuationOrSymbol = RegExp(r'[\p{P}\p{S}]+', unicode: true);

/// Normalizes a text field for the import content hash.
///
/// NFC, trim, collapse all whitespace (including NBSP/NNBSP) to one space,
/// remove control characters, lowercase and keep umlauts (no transliteration).
String normalizeImportHashText(String? value) {
  if (value == null) {
    return '';
  }
  String text = unorm.nfc(value);
  text = text.replaceAll(_control, '');
  text = text.replaceAll(_whitespace, ' ').trim().toLowerCase();
  return text;
}

/// Normalizes a payee/title key used for last-used category suggestions.
///
/// NFC, trim, lowercase, collapse whitespace, remove punctuation, no
/// transliteration. [normalizeImportHashText] additionally preserves
/// punctuation because it feeds the content hash.
String normalizeLastUsedKey(String? value) {
  if (value == null) {
    return '';
  }
  String text = unorm.nfc(value).toLowerCase();
  text = text.replaceAll(_control, '');
  text = text.replaceAll(_punctuationOrSymbol, ' ');
  text = text.replaceAll(_whitespace, ' ').trim();
  return text;
}

String truncateRawExcerpt(String raw, {int maxLength = 160}) {
  String compact = raw.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim();
  if (compact.length <= maxLength) {
    return compact;
  }
  return '${compact.substring(0, maxLength)}…';
}
