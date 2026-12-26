import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_validation.dart';
import 'csv_models.dart';
import 'csv_parser.dart';

final RegExp _ibanToken = RegExp(r'[A-Z]{2}[0-9]{2}(?:\s?[A-Z0-9]){11,30}');
final RegExp _whitespace = RegExp(r'\s+');

void _collectValidIbans(String raw, Set<String> found) {
  final String upper = raw.toUpperCase();
  final String compact = upper.replaceAll(_whitespace, '');
  if (isValidIban(compact)) {
    found.add(compact);
    return;
  }
  for (final RegExpMatch match in _ibanToken.allMatches(upper)) {
    final String normalized = match.group(0)!.replaceAll(_whitespace, '');
    final int maxLength = normalized.length < 34 ? normalized.length : 34;
    for (int length = maxLength; length >= 15; length--) {
      final String candidate = normalized.substring(0, length);
      if (isValidIban(candidate)) {
        found.add(candidate);
        break;
      }
    }
  }
}

String _cell(CsvRecord record, int? index) {
  if (index == null || index < 0 || index >= record.fields.length) {
    return '';
  }
  return record.fields[index];
}

/// Own IBAN analysis for the current CSV layout and mapping: valid values from
/// the mapped "Eigene IBAN" column plus valid mod-97 IBANs in preamble rows
/// before the header. Header synonyms are applied through [mapping].
class CsvOwnIbanAnalysis {
  const CsvOwnIbanAnalysis({required this.ibans});

  final List<String> ibans;

  String? get singleIban => ibans.length == 1 ? ibans.first : null;

  bool get hasMultiple => ibans.length > 1;

  List<CsvBlockingIssue> get blockingIssues => hasMultiple
      ? const <CsvBlockingIssue>[
          CsvBlockingIssue('multipleOwnIbans', 'Bitte je Konto exportieren.'),
        ]
      : const <CsvBlockingIssue>[];
}

CsvOwnIbanAnalysis analyzeCsvOwnIbans({
  required CsvParsedLayout layout,
  required CsvImportMapping mapping,
}) {
  final Set<String> rawCandidates = <String>{};
  if (layout.hasHeader) {
    final int? headerIndex = layout.headerRecordIndex;
    if (headerIndex != null) {
      for (int i = 0; i < headerIndex && i < layout.records.length; i++) {
        rawCandidates.addAll(layout.records[i].fields);
      }
    }
  }
  final int? ownIbanColumn = mapping.ownIbanColumn;
  if (ownIbanColumn != null) {
    for (final CsvRecord record in layout.dataRecords) {
      final String value = _cell(record, ownIbanColumn);
      if (value.isNotEmpty) {
        rawCandidates.add(value);
      }
    }
  }
  final Set<String> found = <String>{};
  for (final String raw in rawCandidates) {
    _collectValidIbans(raw, found);
  }
  return CsvOwnIbanAnalysis(ibans: found.toList(growable: false));
}

Account? findAccountByIban(String iban, List<Account> accounts) {
  for (final Account account in accounts) {
    final String? stored = normalizeIban(account.iban);
    if (stored != null && stored == iban) {
      return account;
    }
  }
  return null;
}

/// Blocking IBAN issues for the selected target account. Archived accounts
/// are never valid targets and produce the restore hint.
List<CsvBlockingIssue> validateOwnIbanForAccount({
  required CsvOwnIbanAnalysis analysis,
  required List<Account> allAccounts,
  required Account? selectedAccount,
}) {
  final List<CsvBlockingIssue> issues = <CsvBlockingIssue>[
    ...analysis.blockingIssues,
  ];
  final String? iban = analysis.singleIban;
  if (iban == null) {
    return issues;
  }
  final Account? match = findAccountByIban(iban, allAccounts);
  if (match != null && match.archivedAt != null) {
    issues.add(
      const CsvBlockingIssue(
        'archivedAccountIban',
        'Das passende Konto ist archiviert – bitte Konto wiederherstellen.',
      ),
    );
  }
  final String? selectedIban = normalizeIban(selectedAccount?.iban);
  if (selectedIban != null && selectedIban != iban) {
    issues.add(
      const CsvBlockingIssue(
        'ibanConflict',
        'Die gespeicherte IBAN des gewählten Kontos weicht von der Datei ab.',
      ),
    );
  }
  return issues;
}

bool shouldOfferAccountIbanSave({
  required CsvOwnIbanAnalysis analysis,
  required Account? selectedAccount,
  required List<Account> allAccounts,
}) {
  final String? iban = analysis.singleIban;
  if (iban == null || selectedAccount == null) {
    return false;
  }
  if (normalizeIban(selectedAccount.iban) != null) {
    return false;
  }
  // Saving would violate IBAN uniqueness on another - possibly archived -
  // account, so never offer a toggle that is doomed to fail at commit.
  final Account? existing = findAccountByIban(iban, allAccounts);
  if (existing != null && existing.id != selectedAccount.id) {
    return false;
  }
  return validateOwnIbanForAccount(
    analysis: analysis,
    allAccounts: allAccounts,
    selectedAccount: selectedAccount,
  ).isEmpty;
}
