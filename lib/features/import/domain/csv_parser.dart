/// Supported CSV field delimiters. Character is the literal separator.
enum CsvDelimiter {
  semicolon(';', 'Semikolon'),
  comma(',', 'Komma'),
  tab('\t', 'Tab'),
  pipe('|', 'Pipe');

  const CsvDelimiter(this.char, this.label);

  final String char;
  final String label;
}

/// One parsed CSV record with its physical start line and raw text.
class CsvRecord {
  const CsvRecord({
    required this.lineNumber,
    required this.fields,
    required this.raw,
    this.malformed = false,
  });

  final int lineNumber;
  final List<String> fields;
  final String raw;
  final bool malformed;

  int get columnCount => fields.length;
}

/// RFC 4180 quote-aware CSV parser.
///
/// Handles embedded delimiters, doubled quotes, quoted CR/LF/CRLF, embedded
/// newlines and a final line without a line break. Malformed rows (bad or
/// unclosed quotes) are flagged without aborting the rest of the file. Blank
/// physical lines are skipped.
List<CsvRecord> parseCsvRecords(String text, CsvDelimiter delimiter) {
  final String sep = delimiter.char;
  final List<CsvRecord> records = <CsvRecord>[];
  final int length = text.length;
  int pos = 0;
  int line = 1;

  while (pos < length) {
    final int rawStart = pos;
    final int startLine = line;
    int rawEnd = pos;
    final List<String> fields = <String>[];
    final StringBuffer field = StringBuffer();
    bool inQuotes = false;
    bool fieldStarted = false;
    bool afterQuote = false;
    bool malformed = false;
    bool recordEnded = false;

    int recordNewlineLength = 0;
    while (pos < length) {
      final String ch = text[pos];
      if (inQuotes) {
        if (ch == '"') {
          if (pos + 1 < length && text[pos + 1] == '"') {
            field.write('"');
            pos += 2;
          } else {
            inQuotes = false;
            afterQuote = true;
            pos++;
          }
        } else if (ch == '\r') {
          if (pos + 1 < length && text[pos + 1] == '\n') {
            field.write('\r\n');
            pos += 2;
            rawEnd = pos;
          } else {
            field.write('\r');
            pos++;
            rawEnd = pos;
          }
          line++;
        } else if (ch == '\n') {
          field.write('\n');
          pos++;
          rawEnd = pos;
          line++;
        } else {
          field.write(ch);
          pos++;
          rawEnd = pos;
        }
        continue;
      }

      if (afterQuote) {
        if (ch == sep) {
          fields.add(field.toString());
          field.clear();
          fieldStarted = false;
          afterQuote = false;
          pos++;
          rawEnd = pos;
          continue;
        }
        if (ch == '\r' || ch == '\n') {
          recordEnded = true;
          recordNewlineLength =
              ch == '\r' && pos + 1 < length && text[pos + 1] == '\n' ? 2 : 1;
          break;
        }
        // Characters after a closing quote are invalid RFC 4180 content.
        malformed = true;
        afterQuote = false;
        field.write(ch);
        pos++;
        rawEnd = pos;
        continue;
      }

      if (ch == '"') {
        if (!fieldStarted && field.isEmpty) {
          inQuotes = true;
          fieldStarted = true;
          pos++;
          rawEnd = pos;
        } else {
          malformed = true;
          field.write(ch);
          pos++;
          rawEnd = pos;
        }
        continue;
      }

      if (ch == sep) {
        fields.add(field.toString());
        field.clear();
        fieldStarted = false;
        pos++;
        rawEnd = pos;
        continue;
      }

      if (ch == '\r' || ch == '\n') {
        recordEnded = true;
        recordNewlineLength =
            ch == '\r' && pos + 1 < length && text[pos + 1] == '\n' ? 2 : 1;
        break;
      }

      field.write(ch);
      fieldStarted = true;
      pos++;
      rawEnd = pos;
    }

    if (inQuotes) {
      malformed = true;
    }
    fields.add(field.toString());
    final String raw = text.substring(rawStart, rawEnd);
    if (raw.trim().isNotEmpty) {
      records.add(
        CsvRecord(
          lineNumber: startLine,
          fields: List<String>.unmodifiable(fields),
          raw: raw,
          malformed: malformed,
        ),
      );
    }
    if (recordEnded) {
      pos += recordNewlineLength;
      line++;
    }
  }
  return records;
}
