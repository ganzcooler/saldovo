import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/import/domain/csv_date_parser.dart';
import 'package:saldovo/features/import/domain/csv_encoding.dart';
import 'package:saldovo/features/import/domain/csv_header_matcher.dart';
import 'package:saldovo/features/import/domain/csv_layout.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/csv_parser.dart';
import 'package:saldovo/features/import/domain/csv_validation.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

List<int> _cp1252(String input) {
  const Map<String, int> special = <String, int>{
    '€': 0x80,
    'ä': 0xE4,
    'ö': 0xF6,
    'ü': 0xFC,
    'ß': 0xDF,
    'Ä': 0xC4,
    'Ö': 0xD6,
    'Ü': 0xDC,
    'é': 0xE9,
  };
  final List<int> bytes = <int>[];
  for (final int rune in input.runes) {
    final String ch = String.fromCharCode(rune);
    if (special.containsKey(ch)) {
      bytes.add(special[ch]!);
    } else if (rune < 128) {
      bytes.add(rune);
    } else {
      bytes.add(0x3F);
    }
  }
  return bytes;
}

Uint8List _utf8(String input, {bool bom = false}) {
  return Uint8List.fromList(<int>[
    if (bom) ...<int>[0xEF, 0xBB, 0xBF],
    ...utf8.encode(input),
  ]);
}

CsvParsedLayout _layout(
  List<int> bytes, {
  CsvParseConfig config = const CsvParseConfig(),
}) {
  return buildCsvParsedLayout(Uint8List.fromList(bytes), config);
}

CsvValidationResult _validate(
  CsvParsedLayout layout, {
  CsvImportMapping? mapping,
  CsvParseConfig config = const CsvParseConfig(),
  String accountId = 'acc-1',
  String today = '2026-12-25',
  List<CsvCategoryOption> categories = const <CsvCategoryOption>[],
  Map<String, String?> lastUsed = const <String, String?>{},
  Set<String> slots = const <String>{},
}) {
  return validateCsvRows(
    CsvValidationRequest(
      columns: layout.columns,
      dataRecords: layout.dataRecords,
      mapping: mapping ?? autoMapCsvColumns(layout.columns),
      config: config,
      accountId: accountId,
      today: today,
      activeCategories: categories,
      lastUsedCategoryIdsByKey: lastUsed,
      activeImportSlots: slots,
    ),
  );
}

String _headerSignature(CsvParsedLayout layout) {
  return layout.columns
      .map((CsvColumn c) => normalizeHeaderName(c.rawName))
      .join('|');
}

void main() {
  test('T01 Sparkasse CSV-CAMT V8: Windows-1252, semicolon, TT.MM.JJ, pending skipped', () {
    const String header =
        '"Auftragskonto";"Buchungstag";"Valutadatum";"Buchungstext";'
        '"Verwendungszweck";"Glaeubiger ID";"Mandatsreferenz";'
        '"Kundenreferenz (End-to-End)";"Sammlerreferenz";'
        '"Lastschrift Ursprungsbetrag";"Auslagenersatz Ruecklastschrift";'
        '"Beguenstigter/Zahlungspflichtiger";"Kontonummer/IBAN";"BIC (SWIFT-Code)";'
        '"Betrag";"Waehrung";"Info"';
    const String csv =
        '$header\r\n'
        '"DE89370400440532013000";"01.12.26";"02.12.26";"Lastschrift";'
        '"Kaffee für Müller";"DE1";"M1";"E1";"";"";"";"REWE";"DE2";"BIC";'
        '"-1190,00";"EUR";"Umsatz gebucht"\r\n'
        '"DE89370400440532013000";"02.12.26";"03.12.26";"Gutschrift";'
        '"Gehalt";"DE1";"M1";"E1";"";"";"";"Arbeitgeber";"DE2";"BIC";'
        '"2000,00";"EUR";"Umsatz gebucht"\r\n'
        '"DE89370400440532013000";"03.12.26";"04.12.26";"Lastschrift";'
        '"Bäcker";"DE1";"M1";"E1";"";"";"";"Bäckerei";"DE2";"BIC";'
        '"-4,50";"EUR";"Umsatz vorgemerkt"\r\n';
    final CsvParsedLayout layout = _layout(_cp1252(csv));
    expect(layout.encoding, CsvEncoding.windows1252);
    expect(layout.delimiter, CsvDelimiter.semicolon);
    expect(layout.headerLineNumber, 1);
    expect(layout.columns, hasLength(17));
    final CsvValidationResult result = _validate(layout);
    expect(result.blockingIssues, isEmpty);
    expect(result.rows, hasLength(3));
    expect(result.rows[0].type, TransactionType.expense);
    expect(result.rows[0].amountCents, 119000);
    expect(result.rows[0].note, 'Kaffee für Müller');
    expect(result.rows[0].title, 'REWE');
    expect(result.rows[1].type, TransactionType.income);
    expect(result.rows[1].amountCents, 200000);
    expect(result.rows[2].state, CsvRowState.skipped);
    expect(result.rows[2].problems.single.message, contains('Vorgemerkt'));
    expect(result.summary.valid, 2);
    expect(result.summary.skipped, 1);
    expect(result.summary.error, 0);
  });

  test('T02 older Sparkasse variant: category only applied when existing', () {
    const String csv =
        'Kontonummer;BLZ;Buchungstag;Verwendungszweck;Betrag;Kategorie;Waehrung\r\n'
        '123;500;01.12.2026;Kaffee für Müller;-4,50;Lebensmittel;EUR\r\n'
        '123;500;02.12.2026;Tanken;-40,00;Unbekannt;EUR\r\n';
    final CsvParsedLayout layout = _layout(_cp1252(csv));
    expect(layout.encoding, CsvEncoding.windows1252);
    expect(layout.columns, hasLength(7));
    final CsvValidationResult result = _validate(
      layout,
      categories: const <CsvCategoryOption>[
        CsvCategoryOption(id: 'food', name: 'Lebensmittel'),
      ],
    );
    expect(result.rows[0].categoryId, 'food');
    expect(result.rows[0].categorySource, 'csv');
    expect(result.rows[0].title, 'Kaffee für Müller');
    expect(result.rows[1].categoryId, isNull);
    expect(
      result.rows[1].problems.any(
        (CsvRowProblem p) => p.code == 'categoryUnknown',
      ),
      isTrue,
    );
  });

  test('T03 ING with 12 preamble lines and duplicate Währung headers', () {
    final String preamble = List<String>.generate(
      12,
      (int i) => 'Vorspann Zeile ${i + 1}',
    ).join('\n');
    const String csv =
        'Buchung;Wertstellungsdatum;Auftraggeber/Empfänger;Buchungstext;'
        'Verwendungszweck;Saldo;Währung;Betrag;Währung\n'
        '01.12.2026;02.12.2026;REWE;Lastschrift;Kaffee;1.000,00;EUR;-4,50;EUR\n';
    final CsvParsedLayout layout = _layout(_utf8('$preamble\n$csv'));
    expect(layout.headerLineNumber, 13);
    expect(layout.columns, hasLength(9));
    expect(
      layout.columns.map((CsvColumn c) => c.label),
      containsAll(<String>['Währung', 'Währung (2)']),
    );
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    expect(layout.columns[mapping.dateColumn!].label, 'Buchung');
    expect(
      layout.columns[mapping.valueDateColumn!].label,
      'Wertstellungsdatum',
    );
    expect(layout.columns[mapping.amountColumn!].label, 'Betrag');
    expect(layout.columns[mapping.currencyColumn!].label, 'Währung');
    final CsvValidationResult result = _validate(layout, mapping: mapping);
    expect(result.blockingIssues, isEmpty);
    expect(result.rows.single.amountCents, 450);
    expect(result.rows.single.type, TransactionType.expense);
    expect(result.rows.single.note, 'Kaffee');
  });

  test('T04 ING old: Valuta fallback and category mapping', () {
    const String csv =
        'Buchung;Valuta;Auftraggeber/Empfänger;Buchungstext;Kategorie;'
        'Verwendungszweck;Saldo;Währung;Betrag;Währung\n'
        '01.12.2026;02.12.2026;REWE;Lastschrift;Lebensmittel;Kaffee;1.000,00;EUR;-4,50;EUR\n'
        ';03.12.2026;REWE;Lastschrift;Unbekannt;Tee;1.000,00;EUR;-2,50;EUR\n';
    final CsvParsedLayout layout = _layout(_utf8(csv));
    expect(layout.columns, hasLength(10));
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    expect(layout.columns[mapping.dateColumn!].label, 'Buchung');
    expect(layout.columns[mapping.valueDateColumn!].label, 'Valuta');
    expect(layout.columns[mapping.categoryColumn!].label, 'Kategorie');
    final CsvValidationResult result = _validate(
      layout,
      mapping: mapping,
      categories: const <CsvCategoryOption>[
        CsvCategoryOption(id: 'food', name: 'Lebensmittel'),
      ],
    );
    expect(result.rows[0].categoryId, 'food');
    expect(result.rows[1].state, CsvRowState.warning);
    expect(result.rows[1].date, '2026-12-03');
    expect(
      result.rows[1].problems.map((CsvRowProblem p) => p.code),
      containsAll(<String>['valueDateUsed', 'categoryUnknown']),
    );
  });

  test(
    'T05 DKB: BOM, preamble, variable amounts, status and directional columns',
    () {
      final String preamble = List<String>.generate(
        4,
        (int i) => 'DKB Vorspann ${i + 1}',
      ).join('\n');
      const String csv =
          'Buchungsdatum;Wertstellung;Status;Zahlungspflichtige*r;'
          'Zahlungsempfänger*in;Verwendungszweck;Umsatztyp;IBAN;Betrag (€);'
          'Gläubiger-ID;Mandatsreferenz;Kundenreferenz\n'
          '01.12.26;02.12.26;Gebucht;Max;Firma;Ref;Eingang;DE1;200;;;\n'
          '02.12.26;03.12.26;Gebucht;Max;Firma;Ref;Ausgang;DE1;-62,3;;;\n'
          '03.12.26;04.12.26;Gebucht;Max;Firma;Ref;Ausgang;DE1;-1.190,00;;;\n'
          '04.12.26;05.12.26;vorgemerkt;Max;Firma;Ref;Eingang;DE1;5,00;;;\n';
      final CsvParsedLayout layout = _layout(
        _utf8('$preamble\n$csv', bom: true),
      );
      expect(layout.encoding, CsvEncoding.utf8);
      expect(layout.headerLineNumber, 5);
      expect(layout.columns.first.label.startsWith('\uFEFF'), isFalse);
      expect(layout.columns, hasLength(12));
      final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
      expect(mapping.directionColumn, isNotNull);
      final CsvValidationResult result = _validate(layout, mapping: mapping);
      expect(result.blockingIssues, isEmpty);
      expect(result.rows[0].title, 'Max');
      expect(result.rows[0].type, TransactionType.income);
      expect(result.rows[0].amountCents, 20000);
      expect(result.rows[1].title, 'Firma');
      expect(result.rows[1].type, TransactionType.expense);
      expect(result.rows[1].amountCents, 6230);
      expect(result.rows[2].amountCents, 119000);
      expect(result.rows[3].state, CsvRowState.skipped);
      expect(result.summary.valid, 3);
      expect(result.summary.skipped, 1);
      expect(result.summary.error, 0);
    },
  );

  test('T06 broken quote affects only that row with line number', () {
    const String csv =
        'Datum;Betrag;Bezeichnung\n'
        '01.12.2026;-4,50;"Bad;quote"x\n'
        '02.12.2026;-5,00;Good\n';
    final CsvParsedLayout layout = _layout(_utf8(csv));
    final CsvValidationResult result = _validate(layout);
    expect(result.rows, hasLength(2));
    expect(result.rows[0].state, CsvRowState.error);
    expect(result.rows[0].rowNumber, 2);
    expect(result.rows[0].problems.single.code, 'malformedQuotes');
    expect(result.rows[1].state, CsvRowState.valid);
    expect(result.rows[1].title, 'Good');
  });

  test('T07 Commerzbank 8 columns: BOM, CRLF, one-decimal amounts, trailing minus in text', () {
    const String csv =
        'Buchungstag;Wertstellung;Umsatzart;Buchungstext;Betrag;Währung;'
        'IBAN Kontoinhaber;Kategorie\r\n'
        '01.12.2026;02.12.2026;Lastschrift;Kaffee;-10,7;EUR;DE1;\r\n'
        '02.12.2026;03.12.2026;Lastschrift;9,90- Test;-1.119,00;EUR;DE1;\r\n';
    final CsvParsedLayout layout = _layout(_utf8(csv, bom: true));
    expect(layout.encoding, CsvEncoding.utf8);
    expect(layout.columns, hasLength(8));
    final CsvValidationResult result = _validate(layout);
    expect(result.rows, hasLength(2));
    expect(result.rows[0].amountCents, 1070);
    expect(result.rows[0].title, 'Kaffee');
    expect(result.rows[1].amountCents, 111900);
    expect(result.rows[1].title, '9,90- Test');
  });

  test('T08 Commerzbank 11 columns uses directional Sender/Empfänger', () {
    const String csv =
        'Buchungstag;Wertstellung;Umsatzart;Buchungstext;Betrag;Währung;'
        'IBAN Kontoinhaber;Kategorie;Sender;Empfänger;Verwendungszweck\n'
        '01.12.2026;02.12.2026;Gutschrift;Gehalt;100,00;EUR;DE1;;'
        'Arbeitgeber;Max;Gehalt Ref\n'
        '02.12.2026;03.12.2026;Lastschrift;Kaffee;-4,50;EUR;DE1;;'
        'Max;REWE;Kaffee Ref\n';
    final CsvParsedLayout layout = _layout(_utf8(csv));
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    expect(layout.columns[mapping.payee.income!].label, 'Sender');
    expect(layout.columns[mapping.payee.expense!].label, 'Empfänger');
    final CsvValidationResult result = _validate(layout, mapping: mapping);
    expect(result.rows[0].type, TransactionType.income);
    expect(result.rows[0].title, 'Arbeitgeber');
    expect(result.rows[0].payee, 'Arbeitgeber');
    expect(result.rows[0].note, 'Gehalt Ref');
    expect(result.rows[1].type, TransactionType.expense);
    expect(result.rows[1].title, 'REWE');
    expect(result.rows[1].payee, 'REWE');
  });

  test('T09 Volksbank 18 columns UTF-8 BOM CRLF and thousand separators', () {
    const String csv =
        'Bezeichnung Auftragskonto;IBAN Auftragskonto;BIC Auftragskonto;'
        'Bankname Auftragskonto;Buchungstag;Valutadatum;Name Zahlungsbeteiligter;'
        'IBAN Zahlungsbeteiligter;BIC (SWIFT-Code) Zahlungsbeteiligter;'
        'Buchungstext;Verwendungszweck;Betrag;Waehrung;Saldo nach Buchung;'
        'Bemerkung;Gekennzeichneter Umsatz;Glaeubiger ID;Mandatsreferenz\r\n'
        'Giro;DE1;BIC;Bank;01.12.2026;02.12.2026;Müller GmbH;DE2;BIC2;'
        'Lastschrift;Rechnung;-1.234,56;EUR;1.000,00;;;DE3;M3\r\n';
    final CsvParsedLayout layout = _layout(_utf8(csv, bom: true));
    expect(layout.columns, hasLength(18));
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    expect(
      layout.columns[mapping.title.single!].label,
      'Name Zahlungsbeteiligter',
    );
    expect(layout.columns[mapping.noteColumn!].label, 'Verwendungszweck');
    final CsvValidationResult result = _validate(layout, mapping: mapping);
    expect(result.rows.single.amountCents, 123456);
    expect(result.rows.single.type, TransactionType.expense);
    expect(result.rows.single.title, 'Müller GmbH');
    expect(result.rows.single.note, 'Rechnung');
  });

  test('T10 N26 old German: comma, ISO date, dot decimal, foreign currency ignored', () {
    const String csv =
        'Datum,Empfänger,Kontonummer,Transaktionstyp,Verwendungszweck,Kategorie,'
        'Betrag (EUR),Amount (Foreign Currency),Type Foreign Currency,Exchange Rate\n'
        '2026-12-01,REWE,DE1,Payment,Kaffee,Lebensmittel,-1.62,12.00,USD,1.0\n';
    final CsvParsedLayout layout = _layout(_utf8(csv));
    expect(layout.delimiter, CsvDelimiter.comma);
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    expect(layout.columns[mapping.dateColumn!].label, 'Datum');
    expect(layout.columns[mapping.amountColumn!].label, 'Betrag (EUR)');
    expect(mapping.currencyColumn, isNull);
    final CsvValidationResult result = _validate(
      layout,
      mapping: mapping,
      categories: const <CsvCategoryOption>[
        CsvCategoryOption(id: 'food', name: 'Lebensmittel'),
      ],
    );
    expect(result.rows.single.amountCents, 162);
    expect(result.rows.single.type, TransactionType.expense);
    expect(result.rows.single.categoryId, 'food');
    expect(result.rows.single.title, 'REWE');
  });

  test('T11 N26 new English: Booking Date preferred over Value Date, EUR amount', () {
    const String csv =
        'Booking Date,Value Date,Partner Name,Partner Iban,Type,Payment Reference,'
        'Account Name,Amount (EUR),Original Amount,Original Currency,Exchange Rate\n'
        '2026-12-02,2026-12-03,REWE,DE1,Card Payment,Ref,Max,-1.62,-1.62,USD,1.0\n';
    final CsvParsedLayout layout = _layout(_utf8(csv));
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    expect(layout.columns[mapping.dateColumn!].label, 'Booking Date');
    expect(layout.columns[mapping.valueDateColumn!].label, 'Value Date');
    final CsvValidationResult result = _validate(layout, mapping: mapping);
    expect(result.rows.single.date, '2026-12-02');
    expect(result.rows.single.amountCents, 162);
    expect(result.rows.single.title, 'REWE');
    expect(result.rows.single.problems, isEmpty);
  });

  test('T12 Revolut: timestamp date, Fee added, PENDING skipped', () {
    const String csv =
        'Type,Product,Started Date,Completed Date,Description,Amount,Fee,Currency,State,Balance\n'
        'CARD_PAYMENT,Card,2026-12-01 09:00:00,2026-12-01 10:00:00,Coffee,-12.34,-0.50,EUR,COMPLETED,100.00\n'
        'CARD_PAYMENT,Card,2026-12-02 09:00:00,2026-12-02 10:00:00,Lunch,-5.00,0,EUR,PENDING,100.00\n';
    final CsvParsedLayout layout = _layout(_utf8(csv));
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    expect(layout.columns[mapping.dateColumn!].label, 'Completed Date');
    expect(layout.columns[mapping.additionalAmountColumn!].label, 'Fee');
    expect(layout.columns[mapping.statusColumn!].label, 'State');
    final CsvValidationResult result = _validate(layout, mapping: mapping);
    expect(result.rows[0].date, '2026-12-01');
    expect(result.rows[0].amountCents, 1284);
    expect(result.rows[0].type, TransactionType.expense);
    expect(result.rows[1].state, CsvRowState.skipped);
    expect(result.rows[1].problems.single.message, contains('Vorgemerkt'));
  });

  test('T13 Postbank: 7 preamble lines, Soll/Haben split, D.M.JJJJ', () {
    final String preamble = List<String>.generate(
      7,
      (int i) => 'Postbank Vorspann ${i + 1}',
    ).join('\n');
    const String csv =
        'Buchungstag;Wert;Umsatzart;Begünstigter / Auftraggeber;Verwendungszweck;'
        'IBAN / Kontonummer;BIC;Kundenreferenz;Mandatsreferenz;Gläubiger ID;'
        'Fremde Gebühren;Betrag;Abweichender Empfänger;Anzahl der Aufträge;'
        'Anzahl der Schecks;Soll;Haben;Währung\n'
        '1.12.2026;2.12.2026;Lastschrift;REWE;Kaffee;DE1;BIC;K1;M1;G1;0,00;10,00;;0;0;10,00;;EUR\n'
        '2.12.2026;3.12.2026;Gutschrift;Arbeitgeber;Gehalt;DE1;BIC;K1;M1;G1;0,00;25,00;;0;0;;25,00;EUR\n'
        '3.12.2026;4.12.2026;Lastschrift;X;Y;DE1;BIC;K1;M1;G1;0,00;5,00;;0;0;5,00;6,00;EUR\n';
    final CsvParsedLayout layout = _layout(_utf8('$preamble\n$csv'));
    expect(layout.headerLineNumber, 8);
    expect(layout.columns, hasLength(18));
    final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
    expect(mapping.amountColumn, isNull);
    expect(layout.columns[mapping.debitColumn!].label, 'Soll');
    expect(layout.columns[mapping.creditColumn!].label, 'Haben');
    final CsvValidationResult result = _validate(layout, mapping: mapping);
    expect(result.rows[0].type, TransactionType.expense);
    expect(result.rows[0].amountCents, 1000);
    expect(result.rows[0].title, 'REWE');
    expect(result.rows[1].type, TransactionType.income);
    expect(result.rows[1].amountCents, 2500);
    expect(result.rows[2].state, CsvRowState.error);
    expect(result.rows[2].problems.single.code, 'bothDebitCredit');
  });

  test('T14 quoted field with embedded delimiter, quotes and newline', () {
    const String csv =
        'Datum;Betrag;Bezeichnung\n'
        '01.12.2026;-4,50;"Kaffee; mit ""Quote""\nund Zeile"\n';
    final CsvParsedLayout layout = _layout(_utf8(csv));
    final CsvValidationResult result = _validate(layout);
    expect(result.rows, hasLength(1));
    expect(result.rows.single.title, 'Kaffee; mit "Quote"\nund Zeile');
    expect(result.rows.single.amountCents, 450);
  });

  test('T15 automatic header detection and manual override lead to same result', () {
    final String preamble = List<String>.generate(
      12,
      (int i) => 'Vorspann ${i + 1}',
    ).join('\n');
    const String csv =
        'Buchung;Wertstellungsdatum;Auftraggeber/Empfänger;Buchungstext;'
        'Verwendungszweck;Saldo;Währung;Betrag;Währung\n'
        '01.12.2026;02.12.2026;REWE;Lastschrift;Kaffee;1.000,00;EUR;-4,50;EUR\n';
    final Uint8List bytes = _utf8('$preamble\n$csv');
    final CsvParsedLayout auto = buildCsvParsedLayout(
      bytes,
      const CsvParseConfig(),
    );
    final CsvParsedLayout manual = buildCsvParsedLayout(
      bytes,
      const CsvParseConfig(headerLineOverride: 13),
    );
    expect(auto.headerLineNumber, 13);
    expect(manual.headerLineNumber, 13);
    expect(_headerSignature(auto), _headerSignature(manual));
    expect(
      _validate(auto).rows.single.amountCents,
      _validate(manual).rows.single.amountCents,
    );
  });

  test('T16 headerless file uses Spalte n labels and manual mapping works', () {
    const String csv =
        '01.12.2026;-4,50;Kaffee\n'
        '02.12.2026;10,00;Gehalt\n';
    final CsvParsedLayout layout = _layout(
      _utf8(csv),
      config: const CsvParseConfig(headerless: true),
    );
    expect(layout.hasHeader, isFalse);
    expect(layout.columns.map((CsvColumn c) => c.label), <String>[
      'Spalte 1',
      'Spalte 2',
      'Spalte 3',
    ]);
    expect(layout.dataRecords, hasLength(2));
    final CsvValidationResult blocked = _validate(layout);
    expect(blocked.blockingIssues, isNotEmpty);
    final CsvValidationResult manual = _validate(
      layout,
      mapping: const CsvImportMapping(
        dateColumn: 0,
        amountColumn: 1,
        title: DirectionalColumnMapping(single: 2),
      ),
    );
    expect(manual.rows, hasLength(2));
    expect(manual.rows[0].title, 'Kaffee');
  });

  test('T17 1.234 context resolves grouping; isolated 1.234 blocks', () {
    const String csv =
        'Datum;Betrag;Bezeichnung\n'
        '01.12.2026;1.234;Test\n'
        '02.12.2026;12,50;Test2\n';
    final CsvValidationResult withContext = _validate(_layout(_utf8(csv)));
    expect(withContext.blockingIssues, isEmpty);
    expect(withContext.rows[0].amountCents, 123400);

    final CsvValidationResult isolated = _validate(
      _layout(_utf8('Datum;Betrag;Bezeichnung\n01.12.2026;1.234;Test\n')),
    );
    expect(
      isolated.blockingIssues.map((CsvBlockingIssue i) => i.code),
      contains('numberFormatAmbiguous'),
    );
  });

  test('T18 slash dates require explicit choice only when ambiguous', () {
    final CsvValidationResult ambiguous = _validate(
      _layout(_utf8('Datum;Betrag;Bezeichnung\n01/02/2025;1,00;A\n')),
    );
    expect(
      ambiguous.blockingIssues.map((CsvBlockingIssue i) => i.code),
      contains('dateFormatAmbiguous'),
    );
    final CsvParsedLayout resolved = _layout(
      _utf8('Datum;Betrag;Bezeichnung\n01/02/2025;1,00;A\n'),
      config: const CsvParseConfig(dateFormatOverride: CsvDateFormat.slashMdy),
    );
    final CsvValidationResult withOverride = _validate(
      resolved,
      config: const CsvParseConfig(dateFormatOverride: CsvDateFormat.slashMdy),
    );
    expect(withOverride.rows.single.date, '2025-01-02');

    final CsvValidationResult unambiguous = _validate(
      _layout(_utf8('Datum;Betrag;Bezeichnung\n30/01/2025;1,00;A\n')),
    );
    expect(unambiguous.blockingIssues, isEmpty);
    expect(unambiguous.rows.single.date, '2025-01-30');
  });

  test(
    'T19 Windows-1252 euro and umlauts decode without control characters',
    () {
      const String csv =
          'Datum;Betrag;Bezeichnung\n'
          '01.12.2026;-4,50 €;Müller Bäckerei\n';
      final CsvParsedLayout layout = _layout(_cp1252(csv));
      expect(layout.encoding, CsvEncoding.windows1252);
      final CsvValidationResult result = _validate(layout);
      expect(result.rows.single.title, 'Müller Bäckerei');
      expect(result.rows.single.amountCents, 450);
      expect(result.rows.single.title!.contains('\u0080'), isFalse);
    },
  );

  test('T20 valid UTF-8 previews as mojibake only under wrong override and repairs with UTF-8', () {
    final Uint8List bytes = _utf8(
      'Datum;Betrag;Bezeichnung\n01.12.2026;-4,50;Müller\n',
    );
    final CsvParsedLayout wrong = buildCsvParsedLayout(
      bytes,
      const CsvParseConfig(encodingOverride: CsvEncoding.windows1252),
    );
    expect(wrong.dataRecords.single.fields[2], 'MÃ¼ller');
    final CsvParsedLayout repaired = buildCsvParsedLayout(
      bytes,
      const CsvParseConfig(encodingOverride: CsvEncoding.utf8),
    );
    final CsvValidationResult result = _validate(
      repaired,
      config: const CsvParseConfig(encodingOverride: CsvEncoding.utf8),
    );
    expect(result.rows.single.title, 'Müller');
  });
}
