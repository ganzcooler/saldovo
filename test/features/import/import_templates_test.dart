import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/import/domain/csv_amount_parser.dart';
import 'package:saldovo/features/import/domain/csv_date_parser.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/import/domain/import_templates.dart';

ImportMappingTemplate _template(
  String id,
  List<String> headers,
  String snapshot,
) {
  return ImportMappingTemplate(
    id: id,
    headerSignature: encodeHeaderSignature(headers),
    mappingSnapshot: snapshot,
  );
}

void main() {
  test('normalizes header names and encodes canonical signature', () {
    final List<CsvColumn> columns = <CsvColumn>[
      const CsvColumn(index: 0, label: 'Datum', rawName: 'Datum'),
      const CsvColumn(index: 1, label: 'Betrag (€)', rawName: 'Betrag (€)'),
      const CsvColumn(index: 2, label: 'Währung', rawName: 'Währung'),
      const CsvColumn(index: 3, label: 'Währung (2)', rawName: 'Währung'),
    ];
    final List<String> normalized = normalizedHeaderNames(columns);
    expect(normalized, <String>['datum', 'betrag eur', 'waehrung', 'waehrung']);
    expect(
      encodeHeaderSignature(normalized),
      '["datum","betrag eur","waehrung","waehrung"]',
    );
    expect(
      decodeHeaderSignature(encodeHeaderSignature(normalized)),
      normalized,
    );
  });

  test(
    'template snapshot includes full mapping but no encoding or delimiter',
    () {
      const CsvImportMapping mapping = CsvImportMapping(
        dateColumn: 0,
        valueDateColumn: 1,
        amountColumn: 2,
        debitColumn: 3,
        creditColumn: 4,
        additionalAmountColumn: 5,
        title: DirectionalColumnMapping(single: 6, income: 7, expense: 8),
        payee: DirectionalColumnMapping(single: 9, income: 10, expense: 11),
        noteColumn: 12,
        categoryColumn: 13,
        currencyColumn: 14,
        statusColumn: 15,
        directionColumn: 16,
        ownIbanColumn: 17,
        counterIbanColumn: 18,
        invertSign: true,
        fallbackCategoryId: 'cat-fallback',
      );
      final String raw = encodeImportTemplate(
        mapping: mapping,
        config: const CsvParseConfig(
          dateFormatOverride: CsvDateFormat.ddMMyyyy,
          numberFormatOverride: CsvNumberFormat.decimalComma,
        ),
        headerLineNumber: 5,
      );
      // Encoding/delimiter are deliberately not part of a template.
      final Map<String, Object?> json = jsonDecode(raw) as Map<String, Object?>;
      expect(json.containsKey('encoding'), isFalse);
      expect(json.containsKey('delimiter'), isFalse);
      expect(json['headerline'], 5);
      expect(json['dateFormat'], 'ddMMyyyy');
      expect(json['numberFormat'], 'decimalComma');

      final ImportTemplatePayload decoded = decodeImportTemplate(raw);
      expect(decoded.headerLineNumber, 5);
      expect(decoded.dateFormat, CsvDateFormat.ddMMyyyy);
      expect(decoded.numberFormat, CsvNumberFormat.decimalComma);
      expect(decoded.mapping.dateColumn, 0);
      expect(decoded.mapping.valueDateColumn, 1);
      expect(decoded.mapping.amountColumn, 2);
      expect(decoded.mapping.debitColumn, 3);
      expect(decoded.mapping.creditColumn, 4);
      expect(decoded.mapping.additionalAmountColumn, 5);
      expect(decoded.mapping.title.single, 6);
      expect(decoded.mapping.title.income, 7);
      expect(decoded.mapping.title.expense, 8);
      expect(decoded.mapping.payee.single, 9);
      expect(decoded.mapping.payee.income, 10);
      expect(decoded.mapping.payee.expense, 11);
      expect(decoded.mapping.noteColumn, 12);
      expect(decoded.mapping.categoryColumn, 13);
      expect(decoded.mapping.currencyColumn, 14);
      expect(decoded.mapping.statusColumn, 15);
      expect(decoded.mapping.directionColumn, 16);
      expect(decoded.mapping.ownIbanColumn, 17);
      expect(decoded.mapping.counterIbanColumn, 18);
      expect(decoded.mapping.invertSign, isTrue);
      expect(decoded.mapping.fallbackCategoryId, 'cat-fallback');
    },
  );

  test('selects exact signature first and otherwise longest prefix', () {
    final List<ImportMappingTemplate> templates = <ImportMappingTemplate>[
      _template('short', <String>['datum', 'betrag'], '{}'),
      _template('long', <String>['datum', 'betrag', 'bezeichnung'], '{}'),
      _template('wrong-order', <String>['betrag', 'datum'], '{}'),
      _template('longer', <String>[
        'datum',
        'betrag',
        'bezeichnung',
        'notiz',
      ], '{}'),
    ];
    expect(
      selectImportMappingTemplate(
        templates: templates,
        normalizedHeaders: <String>['datum', 'betrag'],
      )?.id,
      'short',
    );
    expect(
      selectImportMappingTemplate(
        templates: templates,
        normalizedHeaders: <String>[
          'datum',
          'betrag',
          'bezeichnung',
          'notiz',
          'extra',
        ],
      )?.id,
      'longer',
    );
    expect(
      selectImportMappingTemplate(
        templates: templates,
        normalizedHeaders: <String>[
          'datum',
          'betrag',
          'bezeichnung',
          'anderes',
        ],
      )?.id,
      'long',
    );
    expect(
      selectImportMappingTemplate(
        templates: templates,
        normalizedHeaders: <String>['datum', 'notiz'],
      ),
      isNull,
    );
  });
}
