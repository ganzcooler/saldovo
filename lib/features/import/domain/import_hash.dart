import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'text_normalization.dart';

/// Computes the v1 CSV import content hash.
///
/// Fields are joined with NUL separators; normalized hash fields never contain
/// NUL because control characters are stripped. [signedAmountCents] is negative
/// for expenses and positive for income.
String computeImportHash({
  required String accountId,
  required String isoDate,
  required int signedAmountCents,
  required String title,
  String? payee,
  String? note,
}) {
  final List<String> parts = <String>[
    'v1',
    accountId,
    isoDate,
    '$signedAmountCents',
    'EUR',
    normalizeImportHashText(title),
    normalizeImportHashText(payee),
    normalizeImportHashText(note),
  ];
  final List<int> bytes = utf8.encode(parts.join('\u0000'));
  return sha256.convert(bytes).toString();
}

/// Lookup key for an active import occurrence slot.
String importSlotKey(String importHash, int occurrence) {
  return '$importHash\u0000$occurrence';
}

String importFileSha256(List<int> bytes) {
  return sha256.convert(bytes).toString();
}
