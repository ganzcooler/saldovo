import 'dart:typed_data';

import 'csv_amount_parser.dart';
import 'csv_date_parser.dart';
import 'csv_encoding.dart';
import 'csv_header_matcher.dart';
import 'csv_models.dart';
import 'csv_parser.dart';

int _modalColumnCount(List<CsvRecord> records) {
  if (records.isEmpty) {
    return 0;
  }
  final Map<int, int> counts = <int, int>{};
  for (final CsvRecord record in records) {
    counts.update(
      record.fields.length,
      (int value) => value + 1,
      ifAbsent: () => 1,
    );
  }
  int best = counts.keys.first;
  int bestCount = counts[best]!;
  for (final MapEntry<int, int> entry in counts.entries) {
    if (entry.value > bestCount) {
      best = entry.key;
      bestCount = entry.value;
    }
  }
  return best;
}

bool _looksLikeDateValue(String value) {
  final String trimmed = value.trim();
  if (trimmed.isEmpty) {
    return false;
  }
  return parseCsvDate(trimmed).isValid ||
      RegExp(r'^\d{1,4}[./-]\d{1,2}[./-]\d{1,4}').hasMatch(trimmed);
}

bool _looksLikeAmountValue(String value) {
  final String trimmed = value.trim();
  if (trimmed.isEmpty) {
    return false;
  }
  final CsvAmountParseResult result = parseCsvAmount(trimmed);
  if (result.isValid || result.errorCode == 'amountAmbiguous') {
    return true;
  }
  return RegExp(r'^[-+(€]?\s*[0-9]+([.,][0-9]+)*\s*[€)]?-?$').hasMatch(trimmed);
}

/// Detects the delimiter quote-aware using column consistency, header
/// synonyms and plausibly parseable date/amount cells. Ties prefer `;`.
CsvDelimiter detectCsvDelimiter(String text) {
  CsvDelimiter best = CsvDelimiter.semicolon;
  int bestScore = -1000000000;
  for (final CsvDelimiter candidate in CsvDelimiter.values) {
    final List<CsvRecord> records = parseCsvRecords(text, candidate);
    if (records.isEmpty) {
      continue;
    }
    final List<CsvRecord> sample = records.take(50).toList(growable: false);
    final List<CsvRecord> structured = records
        .where(
          (CsvRecord record) => !record.malformed && record.fields.length >= 2,
        )
        .toList(growable: false);
    if (structured.isEmpty) {
      continue;
    }
    final int modal = _modalColumnCount(structured);
    int consistent = 0;
    for (final CsvRecord record in structured) {
      if (record.fields.length == modal) {
        consistent++;
      }
    }
    final double consistency = consistent / structured.length;
    int bestSynonym = 0;
    for (final CsvRecord record in records.take(30)) {
      final int score = headerSynonymScore(record.fields);
      if (score > bestSynonym) {
        bestSynonym = score;
      }
    }
    int parseable = 0;
    for (final CsvRecord record in sample) {
      if (record.malformed) {
        continue;
      }
      bool hasDate = false;
      bool hasAmount = false;
      for (final String field in record.fields) {
        if (!hasDate && _looksLikeDateValue(field)) {
          hasDate = true;
        }
        if (!hasAmount && _looksLikeAmountValue(field)) {
          hasAmount = true;
        }
      }
      if (hasDate) {
        parseable++;
      }
      if (hasAmount) {
        parseable++;
      }
    }
    int score = (consistency * 10000).round();
    score += bestSynonym * 5000;
    score += parseable * 20;
    score += modal * 100;
    if (modal < 2) {
      score -= 20000;
    }
    if (score > bestScore) {
      bestScore = score;
      best = candidate;
    }
  }
  return best;
}

List<CsvColumn> _buildColumns({
  required int count,
  required List<CsvRecord> dataRecords,
  List<String>? headerFields,
}) {
  final List<CsvColumn> columns = <CsvColumn>[];
  final Set<String> usedLabels = <String>{};
  for (int i = 0; i < count; i++) {
    final String rawName = headerFields != null && i < headerFields.length
        ? headerFields[i].trim()
        : 'Spalte ${i + 1}';
    String base = rawName.isEmpty
        ? (headerFields != null ? 'Spalte ${i + 1}' : rawName)
        : rawName;
    String label = base;
    int suffix = 2;
    while (usedLabels.contains(label.toLowerCase())) {
      label = '$base ($suffix)';
      suffix++;
    }
    usedLabels.add(label.toLowerCase());
    String? sample;
    for (final CsvRecord record in dataRecords) {
      if (i < record.fields.length) {
        final String value = record.fields[i].trim();
        if (value.isNotEmpty) {
          sample = value.length > 60 ? '${value.substring(0, 60)}…' : value;
          break;
        }
      }
    }
    columns.add(
      CsvColumn(
        index: i,
        label: label,
        rawName: rawName.isEmpty ? label : rawName,
        sample: sample,
      ),
    );
  }
  return columns;
}

const int csvMaxFileSizeBytes = 20 * 1024 * 1024;
const int csvMaxDataRows = 50000;

/// Decodes, detects and parses a CSV file with optional user overrides.
CsvParsedLayout buildCsvParsedLayout(
  Uint8List bytes,
  CsvParseConfig config, {
  int maxFileSize = csvMaxFileSizeBytes,
  int maxDataRows = csvMaxDataRows,
}) {
  final CsvEncoding fallbackEncoding =
      config.encodingOverride ?? CsvEncoding.utf8;
  final CsvDelimiter fallbackDelimiter =
      config.delimiterOverride ?? CsvDelimiter.semicolon;

  if (bytes.length > maxFileSize) {
    return CsvParsedLayout(
      encoding: fallbackEncoding,
      encodingRequiresChoice: false,
      delimiter: fallbackDelimiter,
      records: const <CsvRecord>[],
      headerRecordIndex: null,
      headerLineNumber: 0,
      headerConfident: false,
      columns: const <CsvColumn>[],
      dataRecords: const <CsvRecord>[],
      blockingIssues: const <CsvBlockingIssue>[
        CsvBlockingIssue(
          'fileTooLarge',
          'Die Datei ist größer als 20 MB und kann nicht importiert werden.',
        ),
      ],
    );
  }

  final CsvDecodingResult decoded = decodeCsvBytes(
    bytes,
    encodingOverride: config.encodingOverride,
  );
  if (decoded.requiresExplicitChoice) {
    return CsvParsedLayout(
      encoding: decoded.encoding,
      encodingRequiresChoice: true,
      delimiter: fallbackDelimiter,
      records: const <CsvRecord>[],
      headerRecordIndex: null,
      headerLineNumber: 0,
      headerConfident: false,
      columns: const <CsvColumn>[],
      dataRecords: const <CsvRecord>[],
      blockingIssues: const <CsvBlockingIssue>[
        CsvBlockingIssue(
          'encodingRequired',
          'Die Zeichenkodierung ist nicht eindeutig. Bitte wähle das Encoding aus.',
        ),
      ],
    );
  }

  final CsvDelimiter delimiter =
      config.delimiterOverride ?? detectCsvDelimiter(decoded.text);
  final List<CsvRecord> records = parseCsvRecords(decoded.text, delimiter);
  if (records.isEmpty) {
    return CsvParsedLayout(
      encoding: decoded.encoding,
      encodingRequiresChoice: false,
      delimiter: delimiter,
      records: records,
      headerRecordIndex: null,
      headerLineNumber: 0,
      headerConfident: false,
      columns: const <CsvColumn>[],
      dataRecords: const <CsvRecord>[],
      blockingIssues: const <CsvBlockingIssue>[
        CsvBlockingIssue('emptyFile', 'Die Datei enthält keine Daten.'),
      ],
    );
  }

  final List<CsvBlockingIssue> blocking = <CsvBlockingIssue>[];
  int? headerIndex;
  bool headerConfident = false;
  List<CsvRecord> dataRecords;
  List<CsvColumn> columns;

  if (config.headerless) {
    dataRecords = records;
    final int count = _modalColumnCount(
      records.length > 50 ? records.take(50).toList() : records,
    );
    columns = _buildColumns(count: count, dataRecords: dataRecords);
  } else if (config.headerLineOverride != null) {
    headerIndex = records.indexWhere(
      (CsvRecord record) => record.lineNumber == config.headerLineOverride,
    );
    if (headerIndex < 0) {
      blocking.add(
        const CsvBlockingIssue(
          'headerLineInvalid',
          'Die gewählte Kopfzeile wurde nicht gefunden.',
        ),
      );
      headerIndex = null;
      dataRecords = const <CsvRecord>[];
      columns = const <CsvColumn>[];
    } else {
      headerConfident = true;
      dataRecords = records.sublist(headerIndex + 1);
      columns = _buildColumns(
        count: records[headerIndex].fields.length,
        dataRecords: dataRecords,
        headerFields: records[headerIndex].fields,
      );
    }
  } else {
    final CsvHeaderDetection detection = detectHeaderRecord(records);
    headerIndex = detection.recordIndex;
    headerConfident = detection.confident;
    dataRecords = records.sublist(headerIndex + 1);
    columns = _buildColumns(
      count: records[headerIndex].fields.length,
      dataRecords: dataRecords,
      headerFields: records[headerIndex].fields,
    );
  }

  if (dataRecords.length > maxDataRows) {
    blocking.add(
      const CsvBlockingIssue(
        'tooManyRows',
        'Die Datei enthält mehr als 50.000 Datenzeilen und wird nicht importiert.',
      ),
    );
  }

  return CsvParsedLayout(
    encoding: decoded.encoding,
    encodingRequiresChoice: false,
    delimiter: delimiter,
    records: records,
    headerRecordIndex: headerIndex,
    headerLineNumber: headerIndex == null ? 0 : records[headerIndex].lineNumber,
    headerConfident: headerConfident,
    columns: columns,
    dataRecords: dataRecords,
    blockingIssues: blocking,
  );
}
