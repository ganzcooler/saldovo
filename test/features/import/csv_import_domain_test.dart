import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/import/domain/csv_amount_parser.dart';
import 'package:saldovo/features/import/domain/csv_date_parser.dart';
import 'package:saldovo/features/import/domain/csv_encoding.dart';
import 'package:saldovo/features/import/domain/csv_header_matcher.dart';
import 'package:saldovo/features/import/domain/csv_layout.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/csv_parser.dart';
import 'package:saldovo/features/import/domain/csv_validation.dart';
import 'package:saldovo/features/import/domain/import_hash.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/import/domain/text_normalization.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

CsvColumn col(int index, String name, {String? sample}) =>
    CsvColumn(index: index, label: name, rawName: name, sample: sample);

CsvValidationResult validate({
  required List<CsvColumn> columns,
  required CsvRows rows,
  required CsvImportMapping mapping,
  String accountId = 'acc-1',
  String today = '2026-12-25',
  List<CsvCategoryOption> categories = const <CsvCategoryOption>[],
  Map<String, String?> lastUsed = const <String, String?>{},
  Set<String> slots = const <String>{},
  CsvParseConfig config = const CsvParseConfig(),
  int? maxRows,
}) {
  return validateCsvRows(
    CsvValidationRequest(
      columns: columns,
      dataRecords: rows.records,
      mapping: mapping,
      config: config,
      accountId: accountId,
      today: today,
      activeCategories: categories,
      lastUsedCategoryIdsByKey: lastUsed,
      activeImportSlots: slots,
      maxRows: maxRows,
    ),
  );
}

class CsvRows {
  CsvRows(this.records);

  factory CsvRows.parse(
    String csv, {
    CsvDelimiter delimiter = CsvDelimiter.semicolon,
    int firstLine = 2,
  }) {
    final List<CsvRecord> records = parseCsvRecords(csv, delimiter);
    return CsvRows(<CsvRecord>[
      for (int i = 0; i < records.length; i++)
        CsvRecord(
          lineNumber: records[i].lineNumber + firstLine - 1,
          fields: records[i].fields,
          raw: records[i].raw,
          malformed: records[i].malformed,
        ),
    ]);
  }

  final List<CsvRecord> records;
}

void main() {
  group('text normalization and hash', () {
    test(
      'normalizes hash text preserving umlauts and collapses whitespace',
      () {
        expect(normalizeImportHashText('  Müller\u00A0 GmbH  '), 'müller gmbh');
        expect(normalizeImportHashText('Mueller GmbH'), isNot('müller gmbh'));
        expect(normalizeImportHashText('REWE\tSAGT\nDANKE'), 'rewe sagt danke');
        expect(normalizeImportHashText(null), '');
      },
    );

    test('normalizes last-used keys and removes punctuation', () {
      expect(normalizeLastUsedKey('Müller GmbH'), 'müller gmbh');
      expect(normalizeLastUsedKey('müller  gmbh'), 'müller gmbh');
      expect(
        normalizeLastUsedKey('Müller'),
        isNot(normalizeLastUsedKey('Mueller')),
      );
      expect(normalizeLastUsedKey('REWE SAGT DANKE!'), 'rewe sagt danke');
      expect(normalizeLastUsedKey('  Café, Nr. 2 '), 'café nr 2');
    });

    test('hash is stable, signed and separator safe', () {
      final String a = computeImportHash(
        accountId: 'a',
        isoDate: '2026-12-01',
        signedAmountCents: -450,
        title: 'Rewe',
        payee: 'REWE',
        note: 'Kaffee',
      );
      final String b = computeImportHash(
        accountId: 'a',
        isoDate: '2026-12-01',
        signedAmountCents: -450,
        title: '  rewe ',
        payee: 'rewe',
        note: 'kaffee',
      );
      expect(a, b);
      expect(a, hasLength(64));
      expect(
        a,
        isNot(
          computeImportHash(
            accountId: 'a',
            isoDate: '2026-12-01',
            signedAmountCents: 450,
            title: 'Rewe',
            payee: 'REWE',
            note: 'Kaffee',
          ),
        ),
      );
      expect(
        a,
        isNot(
          computeImportHash(
            accountId: 'b',
            isoDate: '2026-12-01',
            signedAmountCents: -450,
            title: 'Rewe',
            payee: 'REWE',
            note: 'Kaffee',
          ),
        ),
      );
      // Embedded separators cannot collide fields.
      expect(
        computeImportHash(
          accountId: 'a',
          isoDate: '2026-12-01',
          signedAmountCents: -1,
          title: 'a\u0000b',
          payee: 'c',
        ),
        isNot(
          computeImportHash(
            accountId: 'a',
            isoDate: '2026-12-01',
            signedAmountCents: -1,
            title: 'a',
            payee: 'b\u0000c',
          ),
        ),
      );
    });
  });

  group('encoding detection', () {
    test('detects UTF-8 and UTF-8 BOM', () {
      final CsvDecodingResult plain = decodeCsvBytes(utf8.encode('Datum;€'));
      expect(plain.encoding, CsvEncoding.utf8);
      expect(plain.text, 'Datum;€');
      expect(plain.requiresExplicitChoice, isFalse);

      final CsvDecodingResult bom = decodeCsvBytes(<int>[
        0xEF,
        0xBB,
        0xBF,
        ...utf8.encode('Datum;Betrag'),
      ]);
      expect(bom.encoding, CsvEncoding.utf8);
      expect(bom.hadBom, isTrue);
      expect(bom.text, 'Datum;Betrag');
    });

    test('falls back to real Windows-1252 including euro and umlauts', () {
      final List<int> bytes = <int>[
        // € ä ö ü in Windows-1252
        0x80, 0x20, 0xE4, 0x20, 0xF6, 0x20, 0xFC,
      ];
      final CsvDecodingResult result = decodeCsvBytes(bytes);
      expect(result.encoding, CsvEncoding.windows1252);
      expect(result.text, '€ ä ö ü');
      expect(result.text.contains('\uFFFD'), isFalse);
    });

    test('respects manual override and never auto-repairs mojibake', () {
      final List<int> utf8Bytes = utf8.encode('Müller');
      final CsvDecodingResult mojibake = decodeCsvBytes(
        utf8Bytes,
        encodingOverride: CsvEncoding.windows1252,
      );
      expect(mojibake.text, 'MÃ¼ller');
      final CsvDecodingResult repaired = decodeCsvBytes(
        utf8Bytes,
        encodingOverride: CsvEncoding.utf8,
      );
      expect(repaired.text, 'Müller');
    });

    test(
      'decodes UTF-16 LE/BE BOMs and requires explicit choice otherwise',
      () {
        final List<int> le = <int>[
          0xFF,
          0xFE,
          ...'A€'.codeUnits.expand((int u) => <int>[u & 0xFF, u >> 8]),
        ];
        final List<int> be = <int>[
          0xFE,
          0xFF,
          ...'A€'.codeUnits.expand((int u) => <int>[u >> 8, u & 0xFF]),
        ];
        expect(decodeCsvBytes(le).encoding, CsvEncoding.utf16Le);
        expect(decodeCsvBytes(le).text, 'A€');
        expect(decodeCsvBytes(be).encoding, CsvEncoding.utf16Be);
        expect(decodeCsvBytes(be).text, 'A€');

        final List<int> noBomLe = le.sublist(2);
        final CsvDecodingResult detected = decodeCsvBytes(noBomLe);
        expect(detected.requiresExplicitChoice, isTrue);
        expect(detected.issueCode, 'encodingUtf16WithoutBom');
        expect(
          decodeCsvBytes(noBomLe, encodingOverride: CsvEncoding.utf16Le).text,
          'A€',
        );

        final CsvDecodingResult replacement = decodeCsvBytes(
          utf8.encode('ok \uFFFD'),
        );
        expect(replacement.requiresExplicitChoice, isTrue);
      },
    );
  });

  group('CSV parser', () {
    test('handles RFC 4180 quoting, embedded delimiters, quotes, CR/LF/CRLF and multiline fields', () {
      const String csv =
          '"a;b";"x ""y""";"line1\r\nline2"\r\n'
          'plain;"with\nnewline";last';
      final List<CsvRecord> records = parseCsvRecords(
        csv,
        CsvDelimiter.semicolon,
      );
      expect(records, hasLength(2));
      expect(records[0].fields, <String>['a;b', 'x "y"', 'line1\r\nline2']);
      expect(records[0].lineNumber, 1);
      expect(records[0].malformed, isFalse);
      expect(records[1].fields, <String>['plain', 'with\nnewline', 'last']);
      expect(records[1].lineNumber, 3);
      expect(records[1].malformed, isFalse);
    });

    test('flags broken quotes and recovers subsequent rows', () {
      const String csv =
          '"Mustermann, Max";Firma";x\n'
          '"Good";Ok;y\n';
      final List<CsvRecord> records = parseCsvRecords(
        csv,
        CsvDelimiter.semicolon,
      );
      expect(records, hasLength(2));
      expect(records[0].malformed, isTrue);
      expect(records[0].lineNumber, 1);
      expect(records[1].malformed, isFalse);
      expect(records[1].fields, <String>['Good', 'Ok', 'y']);
    });

    test(
      'supports trailing delimiter, blank lines and last line without newline',
      () {
        const String csv = '\n\na;b;\n\n1;2;\n3;4;';
        final List<CsvRecord> records = parseCsvRecords(
          csv,
          CsvDelimiter.semicolon,
        );
        expect(records.map((CsvRecord r) => r.lineNumber), <int>[3, 5, 6]);
        expect(records[1].fields, <String>['1', '2', '']);
        expect(records[2].fields, <String>['3', '4', '']);
      },
    );
  });

  group('delimiter, header and mapping detection', () {
    test('detects delimiter quote-aware and prefers semicolon on ties', () {
      expect(
        detectCsvDelimiter('Datum;Betrag;Text\n01.12.2026;-4,50;Kaffee\n'),
        CsvDelimiter.semicolon,
      );
      expect(
        detectCsvDelimiter('Date,Amount,Text\n2026-12-01,-4.50,Coffee\n'),
        CsvDelimiter.comma,
      );
      expect(
        detectCsvDelimiter('Datum\tBetrag\tText\n01.12.2026\t-4,50\tKaffee\n'),
        CsvDelimiter.tab,
      );
      expect(
        detectCsvDelimiter('Datum|Betrag|Text\n01.12.2026|-4,50|Kaffee\n'),
        CsvDelimiter.pipe,
      );
      // Single column: all candidates tie, semicolon wins.
      expect(detectCsvDelimiter('onlyone\nsecond\n'), CsvDelimiter.semicolon);
    });

    test('detects header after preamble and falls back to first full row', () {
      final String ing =
          '\n' * 12 +
          'Buchung;Wertstellungsdatum;Auftraggeber/Empfänger;Buchungstext;'
              'Verwendungszweck;Saldo;Währung;Betrag;Währung\n'
              '01.12.2026;02.12.2026;REWE;Lastschrift;Kaffee;1.000,00;EUR;-4,50;EUR\n';
      final List<CsvRecord> ingRecords = parseCsvRecords(
        ing,
        CsvDelimiter.semicolon,
      );
      final CsvHeaderDetection ingHeader = detectHeaderRecord(ingRecords);
      expect(ingRecords[ingHeader.recordIndex].lineNumber, 13);
      expect(ingHeader.confident, isTrue);

      final List<CsvRecord> headerless = parseCsvRecords(
        'foo;bar\n1;2\n3;4\n',
        CsvDelimiter.semicolon,
      );
      final CsvHeaderDetection fallback = detectHeaderRecord(headerless);
      expect(fallback.confident, isFalse);
      expect(fallback.recordIndex, 0);
    });

    test('makes duplicate header names unique and auto-maps ING/DKB/Postbank/Revolut', () {
      final CsvParsedLayout ingLayout = buildCsvParsedLayout(
        Uint8List.fromList(
          utf8.encode(
            '${'\n' * 12}Buchung;Wertstellungsdatum;Auftraggeber/Empfänger;'
            'Buchungstext;Verwendungszweck;Saldo;Währung;Betrag;Währung\n'
            '01.12.2026;02.12.2026;REWE;Lastschrift;Kaffee;1.000,00;EUR;-4,50;EUR\n',
          ),
        ),
        const CsvParseConfig(),
      );
      expect(ingLayout.blockingIssues, isEmpty);
      expect(ingLayout.headerLineNumber, 13);
      expect(
        ingLayout.columns.map((CsvColumn c) => c.label).toList(),
        containsAll(<String>['Währung', 'Währung (2)']),
      );
      final CsvImportMapping ingMap = autoMapCsvColumns(ingLayout.columns);
      expect(ingLayout.columns[ingMap.dateColumn!].label, 'Buchung');
      expect(
        ingLayout.columns[ingMap.valueDateColumn!].label,
        'Wertstellungsdatum',
      );
      expect(ingLayout.columns[ingMap.amountColumn!].label, 'Betrag');
      expect(
        ingLayout.columns[ingMap.title.single!].label,
        'Auftraggeber/Empfänger',
      );
      expect(
        ingLayout.columns[ingMap.payee.single!].label,
        'Auftraggeber/Empfänger',
      );
      expect(ingLayout.columns[ingMap.noteColumn!].label, 'Verwendungszweck');
      expect(ingLayout.columns[ingMap.currencyColumn!].label, 'Währung');

      final CsvParsedLayout dkbLayout = buildCsvParsedLayout(
        Uint8List.fromList(
          utf8.encode(
            '\n' * 4 +
                'Buchungsdatum;Wertstellung;Status;Zahlungspflichtige*r;'
                    'Zahlungsempfänger*in;Verwendungszweck;Umsatztyp;IBAN;Betrag (€)\n'
                    '01.12.26;02.12.26;Gebucht;Max;Firma;Ref;Ausgang;DE1;-62,3\n',
          ),
        ),
        const CsvParseConfig(),
      );
      expect(dkbLayout.headerLineNumber, 5);
      final CsvImportMapping dkbMap = autoMapCsvColumns(dkbLayout.columns);
      expect(dkbMap.title.income, isNotNull);
      expect(dkbMap.title.expense, isNotNull);
      expect(
        dkbLayout.columns[dkbMap.title.income!].label,
        'Zahlungspflichtige*r',
      );
      expect(
        dkbLayout.columns[dkbMap.title.expense!].label,
        'Zahlungsempfänger*in',
      );
      expect(dkbLayout.columns[dkbMap.directionColumn!].label, 'Umsatztyp');
      expect(dkbLayout.columns[dkbMap.statusColumn!].label, 'Status');

      final CsvParsedLayout postbank = buildCsvParsedLayout(
        Uint8List.fromList(
          utf8.encode(
            '\n' * 7 +
                'Buchungstag;Wert;Umsatzart;Begünstigter / Auftraggeber;'
                    'Verwendungszweck;Betrag;Soll;Haben;Währung\n'
                    '1.12.2026;2.12.2026;Lastschrift;REWE;Kaffee;4,50;4,50;;EUR\n',
          ),
        ),
        const CsvParseConfig(),
      );
      final CsvImportMapping postbankMap = autoMapCsvColumns(postbank.columns);
      expect(postbankMap.amountColumn, isNull);
      expect(postbank.columns[postbankMap.debitColumn!].label, 'Soll');
      expect(postbank.columns[postbankMap.creditColumn!].label, 'Haben');
      expect(
        postbank.columns[postbankMap.title.single!].label,
        'Begünstigter / Auftraggeber',
      );

      final CsvParsedLayout revolut = buildCsvParsedLayout(
        Uint8List.fromList(
          utf8.encode(
            'Type,Product,Started Date,Completed Date,Description,Amount,Fee,Currency,State,Balance\n'
            'CARD_PAYMENT,Card,2026-12-01 10:00:00,2026-12-02 10:00:00,Coffee,-12.34,-0.50,EUR,COMPLETED,100.00\n',
          ),
        ),
        const CsvParseConfig(),
      );
      final CsvImportMapping revolutMap = autoMapCsvColumns(revolut.columns);
      expect(revolut.columns[revolutMap.dateColumn!].label, 'Completed Date');
      expect(revolut.columns[revolutMap.additionalAmountColumn!].label, 'Fee');
      expect(revolut.columns[revolutMap.statusColumn!].label, 'State');
      expect(revolut.columns[revolutMap.title.single!].label, 'Description');
    });
  });

  group('date grammar', () {
    test('parses all supported formats and two-digit years', () {
      expect(parseCsvDate('31.12.2026').isoDate, '2026-12-31');
      expect(parseCsvDate('30.10.26').isoDate, '2026-10-30');
      expect(parseCsvDate('5.1.2026').isoDate, '2026-01-05');
      expect(parseCsvDate('2026-12-01').isoDate, '2026-12-01');
      expect(parseCsvDate('2026-12-01 23:59:59').isoDate, '2026-12-01');
      expect(parseCsvDate('29.02.2024').isValid, isTrue);
      expect(parseCsvDate('31.02.2026').isValid, isFalse);
      expect(parseCsvDate('29.02.2025').isValid, isFalse);
      expect(parseCsvDate('00.00.0000').isValid, isFalse);
      expect(parseCsvDate('01/02/2025').errorCode, 'dateFormatAmbiguous');
      expect(
        parseCsvDate('01/02/2025', format: CsvDateFormat.slashDmy).isoDate,
        '2025-02-01',
      );
      expect(
        parseCsvDate('01/02/2025', format: CsvDateFormat.slashMdy).isoDate,
        '2025-01-02',
      );
    });

    test('requires explicit slash format only when ambiguous', () {
      expect(
        detectCsvDateFormat(<String>['01/02/2025', '03/04/2025']).ambiguous,
        isTrue,
      );
      expect(
        detectCsvDateFormat(<String>['30/01/2025', '02/02/2025']).format,
        CsvDateFormat.slashDmy,
      );
      expect(
        detectCsvDateFormat(<String>['01/30/2025', '02/02/2025']).format,
        CsvDateFormat.slashMdy,
      );
      expect(
        detectCsvDateFormat(<String>[
          '01/02/2025',
        ], override: CsvDateFormat.slashMdy).format,
        CsvDateFormat.slashMdy,
      );
    });
  });

  group('amount grammar', () {
    test('parses signs, grouping and currency variants', () {
      for (final String raw in <String>[
        '-4,50',
        '-4.50',
        '(4,50)',
        '4,50-',
        '4,50- €',
      ]) {
        expect(parseCsvAmount(raw).cents, -450, reason: raw);
      }
      expect(parseCsvAmount('1.190,00').cents, 119000);
      expect(parseCsvAmount('1190,00').cents, 119000);
      expect(parseCsvAmount('1,190.00').cents, 119000);
      expect(parseCsvAmount('1 190,00').cents, 119000);
      expect(parseCsvAmount('1\u00A0190,00').cents, 119000);
      expect(parseCsvAmount('1\u202F190,00').cents, 119000);
      expect(parseCsvAmount("1'190.00").cents, 119000);
      expect(parseCsvAmount('200').cents, 20000);
      expect(parseCsvAmount('-62,3').cents, -6230);
      expect(parseCsvAmount('10,7').cents, 1070);
      expect(parseCsvAmount('0,00').cents, 0);
      expect(parseCsvAmount('12,34 EUR').cents, 1234);
      expect(parseCsvAmount('€ 12,34').cents, 1234);
      expect(
        parseCsvAmount('12.34', format: CsvNumberFormat.decimalDot).cents,
        1234,
      );
      expect(
        parseCsvAmount('12,34', format: CsvNumberFormat.decimalDot).isValid,
        isFalse,
      );
    });

    test('rejects >2 decimals, inconsistent grouping and ambiguous isolated values', () {
      expect(
        parseCsvAmount('1,005', format: CsvNumberFormat.decimalComma).errorCode,
        'amountTooManyDecimals',
      );
      expect(
        parseCsvAmount(
          '12,345',
          format: CsvNumberFormat.decimalComma,
        ).errorCode,
        'amountTooManyDecimals',
      );
      expect(
        parseCsvAmount('1.23.456').errorCode,
        'amountInconsistentGrouping',
      );
      expect(parseCsvAmount('1.234').errorCode, 'amountAmbiguous');
      expect(
        parseCsvAmount('1.234', format: CsvNumberFormat.decimalComma).cents,
        123400,
      );
      expect(
        parseCsvAmount('1.234', format: CsvNumberFormat.decimalDot).errorCode,
        'amountTooManyDecimals',
      );
      expect(parseCsvAmount('12 USD').currencyCode, 'USD');
      expect(parseCsvAmount('abc').errorCode, 'amountInvalid');
      expect(parseCsvAmount('').errorCode, 'amountEmpty');
      expect(parseCsvAmount(r'12 $').currencyCode, 'USD');
    });

    test('detects column context including T17 and rejects mixed columns', () {
      expect(
        detectCsvNumberFormat(<String>['1.234', '12,50']).format,
        CsvNumberFormat.decimalComma,
      );
      expect(detectCsvNumberFormat(<String>['1.234']).ambiguous, isTrue);
      expect(
        detectCsvNumberFormat(<String>['1.190,00', '1,190.00']).ambiguous,
        isTrue,
      );
      expect(
        detectCsvNumberFormat(<String>['1.190,00', '-62,3', '200']).format,
        CsvNumberFormat.decimalComma,
      );
      expect(
        detectCsvNumberFormat(<String>['-1.62', '12.34']).format,
        CsvNumberFormat.decimalDot,
      );
    });
  });

  group('validation pipeline', () {
    test('validates sparse, warning, skipped and error rows with summary', () {
      final List<CsvColumn> columns = <CsvColumn>[
        col(0, 'Datum'),
        col(1, 'Betrag'),
        col(2, 'Text'),
        col(3, 'Status'),
      ];
      final CsvRows rows = CsvRows.parse(
        '01.12.2026;-4,50;REWE;Gebucht\n'
        '02.12.2026;1.234,56;Gehalt;Gebucht\n'
        '03.12.2026;0,00;Null;Gebucht\n'
        '04.12.2026;-2,00;Pending;Vorgemerkt\n'
        '26.12.2026;-3,00;Zukunft;Gebucht\n'
        '31.02.2026;-3,00;Kaputt;Gebucht\n'
        '05.12.2026;;Ohne Betrag;Gebucht\n',
        firstLine: 2,
      );
      final CsvValidationResult result = validate(
        columns: columns,
        rows: rows,
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
          statusColumn: 3,
        ),
        today: '2026-12-25',
      );
      expect(result.blockingIssues, isEmpty);
      final CsvValidationSummary s = result.summary;
      expect(s.rowsTotal, 7);
      expect(s.valid, 2);
      expect(s.skipped, 2);
      expect(s.error, 3);
      expect(s.importable, 2);
      expect(s.sumExpenseCents, 450);
      expect(s.sumIncomeCents, 123456);
      expect(s.dateMin, '2026-12-01');
      expect(s.dateMax, '2026-12-02');
      expect(result.rows[0].state, CsvRowState.valid);
      expect(result.rows[0].rowNumber, 2);
      expect(result.rows[3].state, CsvRowState.skipped);
      expect(result.rows[3].problems.single.message, contains('Vorgemerkt'));
      expect(result.rows[4].problems.single.code, 'futureDate');
      expect(result.rows[5].problems.single.code, 'dateInvalid');
      expect(result.rows[6].problems.single.code, 'amountMissing');
    });

    test(
      'supports split Soll/Haben, additional amount, direction and invert sign',
      () {
        final List<CsvColumn> columns = <CsvColumn>[
          col(0, 'Datum'),
          col(1, 'Soll'),
          col(2, 'Haben'),
          col(3, 'Text'),
          col(4, 'Richtung'),
        ];
        final CsvRows splitRows = CsvRows.parse(
          '01.12.2026;-4,50;;REWE;\n'
          '02.12.2026;;10,00;Gehalt;\n'
          '03.12.2026;2,00;3,00;Both;\n'
          '04.12.2026;0,00;5,00;ZeroDebit;\n',
        );
        final CsvValidationResult split = validate(
          columns: columns,
          rows: splitRows,
          mapping: const CsvImportMapping(
            dateColumn: 0,
            debitColumn: 1,
            creditColumn: 2,
            title: DirectionalColumnMapping(single: 3),
            directionColumn: 4,
          ),
        );
        expect(split.summary.importable, 3);
        expect(split.rows[0].type, TransactionType.expense);
        expect(split.rows[0].amountCents, 450);
        expect(split.rows[1].type, TransactionType.income);
        expect(split.rows[1].amountCents, 1000);
        expect(split.rows[2].state, CsvRowState.error);
        expect(split.rows[3].type, TransactionType.income);
        expect(split.rows[3].amountCents, 500);

        // Additional amount + direction contradiction wins.
        final CsvRows rows = CsvRows.parse(
          '01.12.2026;-100,00;-2,50;Kauf;Ausgang\n'
          '02.12.2026;50,00;1,25;Kauf;Ausgang\n'
          '03.12.2026;20,00;;Kauf;Unklar\n',
        );
        final CsvValidationResult r = validate(
          columns: <CsvColumn>[
            col(0, 'Datum'),
            col(1, 'Betrag'),
            col(2, 'Zusatz'),
            col(3, 'Text'),
            col(4, 'Richtung'),
          ],
          rows: rows,
          mapping: const CsvImportMapping(
            dateColumn: 0,
            amountColumn: 1,
            additionalAmountColumn: 2,
            title: DirectionalColumnMapping(single: 3),
            directionColumn: 4,
          ),
        );
        expect(r.rows[0].amountCents, 10250);
        expect(r.rows[0].type, TransactionType.expense);
        expect(r.rows[1].type, TransactionType.expense);
        expect(
          r.rows[1].problems.any(
            (CsvRowProblem p) => p.code == 'directionContradictsSign',
          ),
          isTrue,
        );
        expect(r.rows[2].type, TransactionType.income);
        expect(
          r.rows[2].problems.any(
            (CsvRowProblem p) => p.code == 'directionUnknown',
          ),
          isTrue,
        );

        final CsvValidationResult inverted = validate(
          columns: <CsvColumn>[
            col(0, 'Datum'),
            col(1, 'Betrag'),
            col(2, 'Text'),
          ],
          rows: CsvRows.parse('01.12.2026;-4,50;Kauf\n'),
          mapping: const CsvImportMapping(
            dateColumn: 0,
            amountColumn: 1,
            title: DirectionalColumnMapping(single: 2),
            invertSign: true,
          ),
        );
        expect(inverted.rows.single.type, TransactionType.income);
      },
    );

    test('value date fallback warns, non-EUR and unknown status behave', () {
      final List<CsvColumn> columns = <CsvColumn>[
        col(0, 'Buchungstag'),
        col(1, 'Wertstellung'),
        col(2, 'Betrag'),
        col(3, 'Text'),
        col(4, 'Währung'),
        col(5, 'Status'),
      ];
      final CsvRows rows = CsvRows.parse(
        ';02.12.2026;-4,50;Kaffee;EUR;Gebucht\n'
        '01.12.2026;;-4,50;Kaffee;USD;Gebucht\n'
        '01.12.2026;;4,50;Seltsam;EUR;Weird\n',
      );
      final CsvValidationResult result = validate(
        columns: columns,
        rows: rows,
        mapping: const CsvImportMapping(
          dateColumn: 0,
          valueDateColumn: 1,
          amountColumn: 2,
          title: DirectionalColumnMapping(single: 3),
          currencyColumn: 4,
          statusColumn: 5,
        ),
      );
      expect(result.rows[0].state, CsvRowState.warning);
      expect(result.rows[0].date, '2026-12-02');
      expect(
        result.rows[0].problems.map((CsvRowProblem p) => p.code),
        contains('valueDateUsed'),
      );
      expect(result.rows[1].state, CsvRowState.skipped);
      expect(result.rows[1].problems.single.code, 'currencyNotEur');
      expect(result.rows[2].state, CsvRowState.warning);
      expect(
        result.rows[2].problems.any(
          (CsvRowProblem p) => p.code == 'statusUnknown',
        ),
        isTrue,
      );
    });

    test(
      'title fallback chain, directional title columns and missing title',
      () {
        final List<CsvColumn> columns = <CsvColumn>[
          col(0, 'Datum'),
          col(1, 'Betrag'),
          col(2, 'Titel'),
          col(3, 'Empfänger'),
          col(4, 'Notiz'),
          col(5, 'Richtung'),
          col(6, 'Eingang'),
          col(7, 'Ausgang'),
        ];
        final CsvRows rows = CsvRows.parse(
          '01.12.2026;-4,50;;REWE;Kaffee;Ausgang;;AusgangText\n'
          '02.12.2026;-5,00;;;Notiz nur;Ausgang;;AusgangText\n'
          '03.12.2026;-6,00;;;;Ausgang;;AusgangText\n'
          '04.12.2026;-7,00;;;;Eingang;EingangText;\n'
          '05.12.2026;8,00;;;;Eingang;EingangText;\n',
        );
        final CsvValidationResult result = validate(
          columns: columns,
          rows: rows,
          mapping: const CsvImportMapping(
            dateColumn: 0,
            amountColumn: 1,
            title: DirectionalColumnMapping(single: 2),
            payee: DirectionalColumnMapping(single: 3),
            noteColumn: 4,
            directionColumn: 5,
          ),
        );
        expect(result.rows[0].title, 'REWE');
        expect(result.rows[0].payee, 'REWE');
        expect(
          result.rows[0].problems.any(
            (CsvRowProblem p) => p.code == 'titleFromPayee',
          ),
          isTrue,
        );
        expect(result.rows[1].title, 'Notiz nur');
        expect(
          result.rows[1].problems.any(
            (CsvRowProblem p) => p.code == 'titleFromNote',
          ),
          isTrue,
        );
        expect(result.rows[2].state, CsvRowState.error);
        expect(
          result.rows[2].problems.any(
            (CsvRowProblem p) => p.code == 'titleMissing',
          ),
          isTrue,
        );

        final CsvValidationResult directional = validate(
          columns: columns,
          rows: rows,
          mapping: const CsvImportMapping(
            dateColumn: 0,
            amountColumn: 1,
            title: DirectionalColumnMapping(income: 6, expense: 7),
            directionColumn: 5,
          ),
        );
        expect(directional.rows[0].title, 'AusgangText');
        expect(directional.rows[3].title, 'EingangText');
        expect(directional.rows[4].title, 'EingangText');
      },
    );

    test(
      'category resolution uses CSV, last-used, fallback and active only',
      () {
        final List<CsvColumn> columns = <CsvColumn>[
          col(0, 'Datum'),
          col(1, 'Betrag'),
          col(2, 'Text'),
          col(3, 'Empfänger'),
          col(4, 'Kategorie'),
        ];
        final CsvRows rows = CsvRows.parse(
          '01.12.2026;-4,50;Kaffee;REWE;Lebensmittel\n'
          '02.12.2026;-5,00;Tank;Aral;Unbekannt\n'
          '03.12.2026;-6,00;Land;ADAC;\n'
          '04.12.2026;-7,00;Sonst;X;\n',
        );
        final CsvValidationResult result = validate(
          columns: columns,
          rows: rows,
          mapping: const CsvImportMapping(
            dateColumn: 0,
            amountColumn: 1,
            title: DirectionalColumnMapping(single: 2),
            payee: DirectionalColumnMapping(single: 3),
            categoryColumn: 4,
            fallbackCategoryId: 'cat-fallback',
          ),
          categories: const <CsvCategoryOption>[
            CsvCategoryOption(id: 'cat-food', name: 'Lebensmittel'),
            CsvCategoryOption(id: 'cat-fuel', name: 'Mobilität'),
            CsvCategoryOption(id: 'cat-fallback', name: 'Sonstiges'),
          ],
          lastUsed: const <String, String?>{
            'aral': 'cat-fuel',
            'adac': 'cat-archived',
          },
        );
        expect(result.rows[0].categoryId, 'cat-food');
        expect(result.rows[0].categorySource, 'csv');
        expect(result.rows[1].categoryId, 'cat-fuel');
        expect(result.rows[1].categorySource, 'lastUsed');
        expect(
          result.rows[1].problems.any(
            (CsvRowProblem p) => p.code == 'categoryUnknown',
          ),
          isTrue,
        );
        // Archived last-used id is ignored -> fallback.
        expect(result.rows[2].categoryId, 'cat-fallback');
        expect(result.rows[2].categorySource, 'fallback');
        expect(result.rows[3].categoryId, 'cat-fallback');
      },
    );

    test('duplicate hash + occurrence slots and soft-deleted slots', () {
      final List<CsvColumn> columns = <CsvColumn>[
        col(0, 'Datum'),
        col(1, 'Betrag'),
        col(2, 'Text'),
      ];
      final CsvRows rows = CsvRows.parse(
        '01.12.2026;-4,50;REWE\n'
        '01.12.2026;-4,50;REWE\n'
        '01.12.2026;-4,50;REWE\n'
        '02.12.2026;-5,00;REWE\n',
      );
      const CsvImportMapping mapping = CsvImportMapping(
        dateColumn: 0,
        amountColumn: 1,
        title: DirectionalColumnMapping(single: 2),
      );
      final String hash = computeImportHash(
        accountId: 'acc-1',
        isoDate: '2026-12-01',
        signedAmountCents: -450,
        title: 'REWE',
      );
      final CsvValidationResult result = validate(
        columns: columns,
        rows: rows,
        mapping: mapping,
        slots: <String>{importSlotKey(hash, 0)},
      );
      expect(result.rows[0].state, CsvRowState.duplicate);
      expect(result.rows[0].importOccurrence, 0);
      expect(result.rows[1].state, CsvRowState.valid);
      expect(result.rows[1].importOccurrence, 1);
      expect(result.rows[2].state, CsvRowState.valid);
      expect(result.rows[2].importOccurrence, 2);
      expect(result.rows[3].state, CsvRowState.valid);
      expect(result.summary.duplicate, 1);
      expect(result.summary.importable, 3);
    });

    test('blocks missing mapping, conflicting amount and ambiguous formats without guessing', () {
      final List<CsvColumn> columns = <CsvColumn>[
        col(0, 'Datum'),
        col(1, 'Betrag'),
        col(2, 'Text'),
      ];
      final CsvRows slashRows = CsvRows.parse('01/02/2025;1.234;Test\n');
      final CsvValidationResult slash = validate(
        columns: columns,
        rows: slashRows,
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
        ),
      );
      expect(
        slash.blockingIssues.map((CsvBlockingIssue i) => i.code),
        containsAll(<String>['dateFormatAmbiguous', 'numberFormatAmbiguous']),
      );

      final CsvValidationResult missing = validate(
        columns: columns,
        rows: CsvRows.parse('01.12.2026;1,00;Test\n'),
        mapping: const CsvImportMapping(),
      );
      expect(
        missing.blockingIssues.map((CsvBlockingIssue i) => i.code),
        containsAll(<String>[
          'dateMappingMissing',
          'amountMappingMissing',
          'titleMappingMissing',
        ]),
      );

      final CsvValidationResult resolved = validate(
        columns: columns,
        rows: slashRows,
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
        ),
        config: const CsvParseConfig(
          dateFormatOverride: CsvDateFormat.slashDmy,
          numberFormatOverride: CsvNumberFormat.decimalComma,
        ),
      );
      expect(resolved.blockingIssues, isEmpty);
      expect(resolved.rows.single.amountCents, 123400);
    });

    test('non-EUR header/amount/additional currency is skipped instead of imported', () {
      final CsvValidationResult headerUsd = validate(
        columns: <CsvColumn>[
          col(0, 'Datum'),
          col(1, 'Betrag (USD)'),
          col(2, 'Bezeichnung'),
        ],
        rows: CsvRows.parse('01.12.2026;-4,50;Test\n'),
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
        ),
      );
      expect(headerUsd.rows.single.state, CsvRowState.skipped);
      expect(headerUsd.rows.single.problems.single.code, 'currencyNotEur');
      expect(headerUsd.rows.single.problems.single.message, contains('USD'));

      final CsvValidationResult headerEur = validate(
        columns: <CsvColumn>[
          col(0, 'Datum'),
          col(1, 'Betrag (EUR)'),
          col(2, 'Bezeichnung'),
        ],
        rows: CsvRows.parse('01.12.2026;-4,50;Test\n'),
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
        ),
      );
      expect(headerEur.rows.single.state, CsvRowState.valid);
      expect(headerEur.rows.single.amountCents, 450);

      final CsvValidationResult splitAdditionalUsd = validate(
        columns: <CsvColumn>[
          col(0, 'Datum'),
          col(1, 'Soll'),
          col(2, 'Haben'),
          col(3, 'Zusatz'),
          col(4, 'Bezeichnung'),
        ],
        rows: CsvRows.parse('01.12.2026;-10,00;;-2,00 USD;Test\n'),
        mapping: const CsvImportMapping(
          dateColumn: 0,
          debitColumn: 1,
          creditColumn: 2,
          additionalAmountColumn: 3,
          title: DirectionalColumnMapping(single: 4),
        ),
      );
      expect(splitAdditionalUsd.rows.single.state, CsvRowState.skipped);
      expect(
        splitAdditionalUsd.rows.single.problems.single.code,
        'currencyNotEur',
      );
    });

    test('directional columns with mapped but empty direction fall back or warn instead of guessing from sign', () {
      final CsvValidationResult result = validate(
        columns: <CsvColumn>[
          col(0, 'Datum'),
          col(1, 'Betrag'),
          col(2, 'Eingang'),
          col(3, 'Ausgang'),
          col(4, 'Richtung'),
          col(5, 'Notiz'),
        ],
        rows: CsvRows.parse('01.12.2026;-4,50;Income;Expense;;\n'),
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(income: 2, expense: 3),
          directionColumn: 4,
          noteColumn: 5,
        ),
      );
      expect(result.rows.single.state, CsvRowState.error);
      expect(result.rows.single.title, isNull);
      expect(
        result.rows.single.problems.map((CsvRowProblem p) => p.code),
        contains('directionMissingForColumns'),
      );
      expect(
        result.rows.single.problems.map((CsvRowProblem p) => p.code),
        contains('titleMissing'),
      );
    });

    test('gekennzeichneter Umsatz header maps to status', () {
      final CsvParsedLayout layout = buildCsvParsedLayout(
        Uint8List.fromList(
          utf8.encode(
            'Datum;Betrag;Bezeichnung;Gekennzeichneter Umsatz\n'
            '01.12.2026;-4,50;Kaffee;\n',
          ),
        ),
        const CsvParseConfig(),
      );
      final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
      expect(
        layout.columns[mapping.statusColumn!].label,
        'Gekennzeichneter Umsatz',
      );
    });

    test('builds transactions and problems for importable rows', () {
      final List<CsvColumn> columns = <CsvColumn>[
        col(0, 'Datum'),
        col(1, 'Betrag'),
        col(2, 'Text'),
      ];
      final CsvValidationResult result = validate(
        columns: columns,
        rows: CsvRows.parse('01.12.2026;-4,50;REWE\n02.12.2026;0,00;Null\n'),
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
        ),
      );
      int seq = 0;
      final List<Transaction> transactions = buildImportedTransactions(
        result: result,
        batchId: 'batch-1',
        accountId: 'acc-1',
        idGenerator: () => 'tx-${seq++}',
      );
      expect(transactions, hasLength(1));
      expect(transactions.single.id, 'tx-0');
      expect(transactions.single.type, TransactionType.expense);
      expect(transactions.single.amountCents, 450);
      expect(transactions.single.occurredAt, '2026-12-01T00:00');
      expect(transactions.single.importBatchId, 'batch-1');
      expect(transactions.single.importHash, hasLength(64));
      expect(transactions.single.importOccurrence, 0);
      final List<ImportProblem> problems = buildImportProblems(
        result: result,
        batchId: 'batch-1',
        idGenerator: () => 'p-${seq++}',
      );
      expect(problems, hasLength(1));
      expect(problems.single.severity, ImportProblemSeverity.skipped);
      expect(problems.single.rowNumber, 3);
    });
  });
}
