import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/import/domain/csv_header_matcher.dart';
import 'package:saldovo/features/import/domain/csv_layout.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/csv_validation.dart';
import 'package:saldovo/features/import/domain/import_iban.dart';

const String _ibanDe = 'DE89370400440532013000';
const String _ibanGb = 'GB82WEST12345698765432';
const String _ibanFr = 'FR1420041010050500013M02606';
const String _ibanNl = 'NL91ABNA0417164300';

CsvParsedLayout _layout(String csv) {
  return buildCsvParsedLayout(
    Uint8List.fromList(utf8.encode(csv)),
    const CsvParseConfig(),
  );
}

Account _account({required String id, String? iban, DateTime? archivedAt}) {
  return Account(
    id: id,
    name: id,
    type: AccountType.asset,
    icon: AccountIcon.bank,
    sortOrder: 0,
    iban: iban,
    archivedAt: archivedAt,
  );
}

void main() {
  group('own IBAN detection', () {
    test('detects mapped own IBAN via header synonyms and normalizes', () {
      final CsvParsedLayout layout = _layout(
        'Datum;Betrag;Bezeichnung;IBAN Kontoinhaber\n'
        '01.12.2026;-4,50;Kaffee;de89 3704 0044 0532 0130 00\n'
        '02.12.2026;-2,00;Brot;DE89 3704 0044 0532 0130 00\n',
      );
      final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
      expect(mapping.ownIbanColumn, 3);
      final CsvOwnIbanAnalysis analysis = analyzeCsvOwnIbans(
        layout: layout,
        mapping: mapping,
      );
      expect(analysis.ibans, <String>[_ibanDe]);
      expect(analysis.singleIban, _ibanDe);
      expect(analysis.blockingIssues, isEmpty);
    });

    test('detects valid mod-97 IBANs in preamble rows', () {
      final CsvParsedLayout layout = _layout(
        'Kontoinformation;DE89 3704 0044 0532 0130 00\n'
        'Datum;Betrag;Bezeichnung\n'
        '01.12.2026;-4,50;Kaffee\n',
      );
      final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
      final CsvOwnIbanAnalysis analysis = analyzeCsvOwnIbans(
        layout: layout,
        mapping: mapping,
      );
      expect(analysis.ibans, <String>[_ibanDe]);
    });

    test(
      'ignores invalid checksums and accepts mapped column changes live',
      () {
        final CsvParsedLayout layout = _layout(
          'Datum;Betrag;Bezeichnung;Auftragskonto;Alternative IBAN\n'
          '01.12.2026;-4,50;Kaffee;DE00370400440532013000;$_ibanGb\n',
        );
        final CsvImportMapping auto = autoMapCsvColumns(layout.columns);
        expect(auto.ownIbanColumn, 3);
        expect(
          analyzeCsvOwnIbans(layout: layout, mapping: auto).ibans,
          isEmpty,
        );
        final CsvOwnIbanAnalysis remapped = analyzeCsvOwnIbans(
          layout: layout,
          mapping: auto.copyWith(ownIbanColumn: 4),
        );
        expect(remapped.ibans, <String>[_ibanGb]);
      },
    );

    test('blocks multiple distinct valid own IBANs with export hint', () {
      final CsvParsedLayout layout = _layout(
        'Datum;Betrag;Bezeichnung;IBAN Auftragskonto\n'
        '01.12.2026;-4,50;Kaffee;$_ibanDe\n'
        '02.12.2026;-2,00;Brot;$_ibanGb\n',
      );
      final CsvOwnIbanAnalysis analysis = analyzeCsvOwnIbans(
        layout: layout,
        mapping: autoMapCsvColumns(layout.columns),
      );
      expect(analysis.ibans, <String>[_ibanDe, _ibanGb]);
      expect(analysis.blockingIssues, hasLength(1));
      expect(analysis.blockingIssues.single.code, 'multipleOwnIbans');
      expect(
        analysis.blockingIssues.single.message,
        'Bitte je Konto exportieren.',
      );
    });
  });

  group('IBAN account matching', () {
    final Account active = _account(id: 'active', iban: _ibanDe);
    final Account archived = _account(
      id: 'archived',
      iban: _ibanGb,
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    final Account noIban = _account(id: 'no-iban');
    final Account otherIban = _account(id: 'other', iban: _ibanFr);
    final List<Account> all = <Account>[active, archived, noIban, otherIban];

    test('matches active account without blocking', () {
      const CsvOwnIbanAnalysis analysis = CsvOwnIbanAnalysis(
        ibans: <String>[_ibanDe],
      );
      expect(
        validateOwnIbanForAccount(
          analysis: analysis,
          allAccounts: all,
          selectedAccount: active,
        ),
        isEmpty,
      );
      expect(
        shouldOfferAccountIbanSave(
          analysis: analysis,
          selectedAccount: active,
          allAccounts: all,
        ),
        isFalse,
      );
      expect(findAccountByIban(_ibanDe, all)?.id, 'active');
    });

    test('blocks when only an archived account matches', () {
      const CsvOwnIbanAnalysis analysis = CsvOwnIbanAnalysis(
        ibans: <String>[_ibanGb],
      );
      final List<CsvBlockingIssue> issues = validateOwnIbanForAccount(
        analysis: analysis,
        allAccounts: all,
        selectedAccount: noIban,
      );
      expect(issues.map((CsvBlockingIssue i) => i.code), <String>[
        'archivedAccountIban',
      ]);
      expect(issues.single.message, contains('Konto wiederherstellen'));
      expect(
        shouldOfferAccountIbanSave(
          analysis: analysis,
          selectedAccount: noIban,
          allAccounts: all,
        ),
        isFalse,
      );
    });

    test('blocks selected account with a different stored IBAN', () {
      const CsvOwnIbanAnalysis analysis = CsvOwnIbanAnalysis(
        ibans: <String>[_ibanDe],
      );
      final List<CsvBlockingIssue> issues = validateOwnIbanForAccount(
        analysis: analysis,
        allAccounts: all,
        selectedAccount: otherIban,
      );
      expect(issues.map((CsvBlockingIssue i) => i.code), <String>[
        'ibanConflict',
      ]);
      expect(issues.single.message, contains('weicht'));
    });

    test('offers saving IBAN on a selected account without stored IBAN', () {
      const CsvOwnIbanAnalysis unmatched = CsvOwnIbanAnalysis(
        ibans: <String>[_ibanNl],
      );
      expect(
        validateOwnIbanForAccount(
          analysis: unmatched,
          allAccounts: all,
          selectedAccount: noIban,
        ),
        isEmpty,
      );
      expect(
        shouldOfferAccountIbanSave(
          analysis: unmatched,
          selectedAccount: noIban,
          allAccounts: all,
        ),
        isTrue,
      );
      expect(
        shouldOfferAccountIbanSave(
          analysis: const CsvOwnIbanAnalysis(ibans: <String>[]),
          selectedAccount: noIban,
          allAccounts: all,
        ),
        isFalse,
      );
      // Saving the IBAN on another account would violate uniqueness.
      expect(
        shouldOfferAccountIbanSave(
          analysis: const CsvOwnIbanAnalysis(ibans: <String>[_ibanDe]),
          selectedAccount: noIban,
          allAccounts: all,
        ),
        isFalse,
      );
    });
  });

  group('counter-IBAN row skip', () {
    CsvValidationResult validateRows(
      String csv, {
      Set<String> ownIbans = const <String>{_ibanDe, _ibanGb},
    }) {
      final CsvParsedLayout layout = _layout(csv);
      final CsvImportMapping mapping = autoMapCsvColumns(layout.columns);
      return validateCsvRows(
        CsvValidationRequest(
          columns: layout.columns,
          dataRecords: layout.dataRecords,
          mapping: mapping,
          config: const CsvParseConfig(),
          accountId: 'active',
          today: '2026-12-25',
          activeCategories: const <CsvCategoryOption>[],
          lastUsedCategoryIdsByKey: const <String, String?>{},
          activeImportSlots: const <String>{},
          ownAccountIbans: ownIbans,
        ),
      );
    }

    test(
      'skips rows matching active or archived own accounts with exact reason',
      () {
        final CsvValidationResult result = validateRows(
          'Datum;Betrag;Bezeichnung;Gegen-IBAN\n'
          '01.12.2026;-4,50;Kaffee;DE89 3704 0044 0532 0130 00\n'
          '02.12.2026;10,00;Gehalt;GB82WEST12345698765432\n'
          '03.12.2026;-2,00;Brot;FR1420041010050500013M02606\n'
          '04.12.2026;-1,00;Umbuchung eigenes Konto;\n',
        );
        expect(result.summary.skipped, 2);
        expect(result.summary.valid, 2);
        for (final CsvValidatedRow row in result.rows.take(2)) {
          expect(row.state, CsvRowState.skipped);
          expect(row.problems.single.code, 'ownTransfer');
          expect(
            row.problems.single.message,
            'Umbuchung zwischen eigenen Konten – in v1 manuell erfassen',
          );
        }
        expect(result.rows[2].state, CsvRowState.valid);
        // No text guessing when counter-IBAN does not match an own account.
        expect(result.rows[3].state, CsvRowState.valid);
      },
    );

    test('does not skip invalid counter IBANs or guesses from text', () {
      final CsvValidationResult result = validateRows(
        'Datum;Betrag;Bezeichnung;Empfänger;Gegen-IBAN\n'
        '01.12.2026;-4,50;Umbuchung an Girokonto;Girokonto;DE00370400440532013000\n'
        '02.12.2026;-4,50;Umbuchung;Girokonto;\n',
      );
      expect(result.summary.skipped, 0);
      expect(result.summary.importable, 2);
    });
  });
}
