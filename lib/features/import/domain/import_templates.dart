import 'dart:convert';

import 'csv_amount_parser.dart';
import 'csv_date_parser.dart';
import 'csv_header_matcher.dart';
import 'csv_models.dart';
import 'import_models.dart';
import 'import_snapshot.dart';

/// Normalized header names in original column order.
List<String> normalizedHeaderNames(List<CsvColumn> columns) {
  return columns
      .map((CsvColumn column) => normalizeHeaderName(column.rawName))
      .toList(growable: false);
}

/// Canonical JSON array used as the unique template header signature.
String encodeHeaderSignature(List<String> normalizedHeaders) {
  return jsonEncode(normalizedHeaders);
}

List<String>? decodeHeaderSignature(String signature) {
  try {
    final Object? decoded = jsonDecode(signature);
    if (decoded is! List) {
      return null;
    }
    if (decoded.any((Object? element) => element is! String)) {
      return null;
    }
    return decoded.cast<String>().toList(growable: false);
  } on FormatException {
    return null;
  }
}

T? _enumByName<T extends Enum>(List<T> values, Object? name) {
  if (name is! String) {
    return null;
  }
  for (final T value in values) {
    if (value.name == name) {
      return value;
    }
  }
  return null;
}

/// Whether [prefix] equals the start of [headers] (appended columns allowed).
bool isNormalizedHeaderPrefix(List<String> prefix, List<String> headers) {
  if (prefix.length > headers.length) {
    return false;
  }
  for (int i = 0; i < prefix.length; i++) {
    if (prefix[i] != headers[i]) {
      return false;
    }
  }
  return true;
}

class ImportTemplatePayload {
  const ImportTemplatePayload({
    required this.mapping,
    required this.headerLineNumber,
    required this.dateFormat,
    required this.numberFormat,
  });

  final CsvImportMapping mapping;
  final int? headerLineNumber;
  final CsvDateFormat? dateFormat;
  final CsvNumberFormat? numberFormat;
}

/// Encodes the reusable mapping template. Encoding and delimiter are per-file
/// detection and intentionally excluded.
String encodeImportTemplate({
  required CsvImportMapping mapping,
  required CsvParseConfig config,
  required int? headerLineNumber,
  CsvDateFormat? resolvedDateFormat,
  CsvNumberFormat? resolvedNumberFormat,
}) {
  final Map<String, Object?> data = <String, Object?>{
    'formatVersion': 1,
    'headerline': headerLineNumber,
    'dateFormat': (config.dateFormatOverride ?? resolvedDateFormat)?.name,
    'numberFormat': (config.numberFormatOverride ?? resolvedNumberFormat)?.name,
    'mapping': csvMappingToJson(mapping),
  };
  return jsonEncode(data);
}

ImportTemplatePayload decodeImportTemplate(String raw) {
  final Object? decoded = jsonDecode(raw);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Invalid mapping template');
  }
  final Object? version = decoded['formatVersion'];
  if (version != null && version != 1) {
    throw FormatException('Unsupported mapping template version: $version');
  }
  final Object? mappingRaw = decoded['mapping'];
  if (mappingRaw is! Map) {
    throw const FormatException('Invalid mapping template');
  }
  return ImportTemplatePayload(
    mapping: csvMappingFromJson(mappingRaw.cast<String, Object?>()),
    headerLineNumber: decoded['headerline'] is int
        ? decoded['headerline']! as int
        : null,
    dateFormat: _enumByName(CsvDateFormat.values, decoded['dateFormat']),
    numberFormat: _enumByName(CsvNumberFormat.values, decoded['numberFormat']),
  );
}

/// Exact signature match wins; otherwise the longest template whose normalized
/// headers are a prefix of [normalizedHeaders]. Columns appended at the end of
/// the file remain unmapped.
ImportMappingTemplate? selectImportMappingTemplate({
  required List<ImportMappingTemplate> templates,
  required List<String> normalizedHeaders,
}) {
  ImportMappingTemplate? exact;
  ImportMappingTemplate? prefix;
  int prefixLength = -1;
  for (final ImportMappingTemplate template in templates) {
    final List<String>? candidate = decodeHeaderSignature(
      template.headerSignature,
    );
    if (candidate == null ||
        !isNormalizedHeaderPrefix(candidate, normalizedHeaders)) {
      continue;
    }
    if (candidate.length == normalizedHeaders.length) {
      exact = template;
      break;
    }
    if (candidate.length > prefixLength) {
      prefix = template;
      prefixLength = candidate.length;
    }
  }
  return exact ?? prefix;
}
