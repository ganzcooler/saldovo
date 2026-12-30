import 'dart:convert';

import 'csv_amount_parser.dart';
import 'csv_date_parser.dart';
import 'csv_encoding.dart';
import 'csv_models.dart';
import 'csv_parser.dart';

Map<String, Object?> csvMappingToJson(CsvImportMapping mapping) {
  return <String, Object?>{
    'date': mapping.dateColumn,
    'valueDate': mapping.valueDateColumn,
    'amount': mapping.amountColumn,
    'debit': mapping.debitColumn,
    'credit': mapping.creditColumn,
    'additionalAmount': mapping.additionalAmountColumn,
    'title': <String, Object?>{
      'single': mapping.title.single,
      'income': mapping.title.income,
      'expense': mapping.title.expense,
    },
    'payee': <String, Object?>{
      'single': mapping.payee.single,
      'income': mapping.payee.income,
      'expense': mapping.payee.expense,
    },
    'note': mapping.noteColumn,
    'category': mapping.categoryColumn,
    'currency': mapping.currencyColumn,
    'status': mapping.statusColumn,
    'direction': mapping.directionColumn,
    'ownIban': mapping.ownIbanColumn,
    'counterIban': mapping.counterIbanColumn,
    'invertSign': mapping.invertSign,
    'fallbackCategoryId': mapping.fallbackCategoryId,
  };
}

int? _intOrNull(Object? value) => value is int ? value : null;

String? _stringOrNull(Object? value) => value is String ? value : null;

DirectionalColumnMapping _directionalFromJson(Object? raw) {
  if (raw is! Map) {
    return const DirectionalColumnMapping();
  }
  return DirectionalColumnMapping(
    single: _intOrNull(raw['single']),
    income: _intOrNull(raw['income']),
    expense: _intOrNull(raw['expense']),
  );
}

CsvImportMapping csvMappingFromJson(Map<String, Object?> mapping) {
  return CsvImportMapping(
    dateColumn: _intOrNull(mapping['date']),
    valueDateColumn: _intOrNull(mapping['valueDate']),
    amountColumn: _intOrNull(mapping['amount']),
    debitColumn: _intOrNull(mapping['debit']),
    creditColumn: _intOrNull(mapping['credit']),
    additionalAmountColumn: _intOrNull(mapping['additionalAmount']),
    title: _directionalFromJson(mapping['title']),
    payee: _directionalFromJson(mapping['payee']),
    noteColumn: _intOrNull(mapping['note']),
    categoryColumn: _intOrNull(mapping['category']),
    currencyColumn: _intOrNull(mapping['currency']),
    statusColumn: _intOrNull(mapping['status']),
    directionColumn: _intOrNull(mapping['direction']),
    ownIbanColumn: _intOrNull(mapping['ownIban']),
    counterIbanColumn: _intOrNull(mapping['counterIban']),
    invertSign: mapping['invertSign'] == true,
    fallbackCategoryId: mapping['fallbackCategoryId'] is String
        ? mapping['fallbackCategoryId']! as String
        : null,
  );
}

/// Encodes the read-only mapping snapshot stored with an import batch.
String encodeImportSnapshot({
  required CsvImportMapping mapping,
  required CsvParseConfig config,
  required CsvEncoding encoding,
  required CsvDelimiter delimiter,
  required bool headerless,
  required int? headerLineNumber,
  required List<CsvColumn> columns,
  CsvDateFormat? resolvedDateFormat,
  CsvNumberFormat? resolvedNumberFormat,
}) {
  final Map<String, Object?> data = <String, Object?>{
    'formatVersion': 1,
    'encoding': encoding.name,
    'delimiter': delimiter.name,
    'headerline': headerless ? null : headerLineNumber,
    'headerless': headerless,
    'dateFormat': (config.dateFormatOverride ?? resolvedDateFormat)?.name,
    'numberFormat': (config.numberFormatOverride ?? resolvedNumberFormat)?.name,
    'columns': columns.map((CsvColumn c) => c.label).toList(growable: false),
    'mapping': csvMappingToJson(mapping),
  };
  return jsonEncode(data);
}

/// Parsed view of a stored mapping snapshot for the batch detail screen.
class ImportSnapshotView {
  const ImportSnapshotView({
    required this.formatVersion,
    required this.encoding,
    required this.delimiter,
    required this.headerless,
    required this.headerLine,
    required this.dateFormat,
    required this.numberFormat,
    required this.columns,
    required this.mapping,
    required this.raw,
  });

  final int formatVersion;
  final String encoding;
  final String delimiter;
  final bool headerless;
  final int? headerLine;
  final String? dateFormat;
  final String? numberFormat;
  final List<String> columns;
  final Map<String, Object?> mapping;
  final String raw;

  String columnLabel(Object? index) {
    if (index is! int || index < 0 || index >= columns.length) {
      return '—';
    }
    return columns[index];
  }

  String mappingColumn(String key, {String? nested}) {
    Object? value = mapping[key];
    if (nested != null && value is Map) {
      value = value[nested];
    }
    return columnLabel(value);
  }

  static ImportSnapshotView parse(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Invalid mapping snapshot');
    }
    final Object? mappingRaw = decoded['mapping'];
    final Map<String, Object?> mapping = mappingRaw is Map
        ? mappingRaw.cast<String, Object?>()
        : <String, Object?>{};
    final Object? columnsRaw = decoded['columns'];
    final List<String> columns = columnsRaw is List
        ? columnsRaw.map((Object? e) => '${e ?? ''}').toList(growable: false)
        : const <String>[];
    return ImportSnapshotView(
      formatVersion: decoded['formatVersion'] is int
          ? decoded['formatVersion']! as int
          : 1,
      encoding: '${decoded['encoding'] ?? ''}',
      delimiter: '${decoded['delimiter'] ?? ''}',
      headerless: decoded['headerless'] == true,
      headerLine: decoded['headerline'] is int
          ? decoded['headerline']! as int
          : null,
      dateFormat: _stringOrNull(decoded['dateFormat']),
      numberFormat: _stringOrNull(decoded['numberFormat']),
      columns: columns,
      mapping: mapping,
      raw: raw,
    );
  }
}

String encodingLabelFromName(String name) {
  for (final CsvEncoding value in CsvEncoding.values) {
    if (value.name == name) {
      return value.label;
    }
  }
  return name;
}

String delimiterLabelFromName(String name) {
  for (final CsvDelimiter value in CsvDelimiter.values) {
    if (value.name == name) {
      return value.label;
    }
  }
  return name;
}

String dateFormatLabel(String? name) {
  if (name == null) {
    return '—';
  }
  for (final CsvDateFormat value in CsvDateFormat.values) {
    if (value.name == name) {
      return value.pattern;
    }
  }
  return name;
}

String numberFormatLabel(String? name) {
  if (name == null) {
    return '—';
  }
  for (final CsvNumberFormat value in CsvNumberFormat.values) {
    if (value.name == name) {
      return value.pattern;
    }
  }
  return name;
}
