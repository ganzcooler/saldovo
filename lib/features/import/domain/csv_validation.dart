import '../../../core/domain/name_key.dart';
import '../../accounts/domain/account_validation.dart';
import '../../transactions/domain/transaction.dart';
import 'csv_amount_parser.dart';
import 'csv_date_parser.dart';
import 'csv_models.dart';
import 'csv_parser.dart';
import 'import_hash.dart';
import 'import_models.dart';
import 'text_normalization.dart';

enum CsvRowState { valid, warning, duplicate, skipped, error }

class CsvRowProblem {
  const CsvRowProblem({
    required this.severity,
    required this.code,
    required this.message,
  });

  final ImportProblemSeverity severity;
  final String code;
  final String message;
}

class CsvCategoryOption {
  const CsvCategoryOption({required this.id, required this.name});

  final String id;
  final String name;
}

class CsvValidatedRow {
  const CsvValidatedRow({
    required this.recordIndex,
    required this.rowNumber,
    required this.rawExcerpt,
    required this.state,
    required this.problems,
    this.date,
    this.type,
    this.amountCents,
    this.title,
    this.payee,
    this.note,
    this.categoryId,
    this.categorySource,
    this.categoryKey,
    this.importHash,
    this.importOccurrence,
  });

  final int recordIndex;
  final int rowNumber;
  final String rawExcerpt;
  final CsvRowState state;
  final List<CsvRowProblem> problems;
  final String? date;
  final TransactionType? type;

  /// Positive magnitude in cents.
  final int? amountCents;
  final String? title;
  final String? payee;
  final String? note;
  final String? categoryId;
  final String? categorySource;
  final String? categoryKey;
  final String? importHash;
  final int? importOccurrence;

  bool get importable =>
      state == CsvRowState.valid || state == CsvRowState.warning;

  bool get hasWarnings => problems.any(
    (CsvRowProblem p) => p.severity == ImportProblemSeverity.warning,
  );

  int get signedAmountCents {
    final int cents = amountCents ?? 0;
    if (type == TransactionType.income) {
      return cents;
    }
    if (type == TransactionType.expense) {
      return -cents;
    }
    return 0;
  }
}

class CsvValidationSummary {
  const CsvValidationSummary({
    required this.rowsTotal,
    required this.valid,
    required this.warning,
    required this.duplicate,
    required this.skipped,
    required this.error,
    required this.importable,
    this.dateMin,
    this.dateMax,
    required this.sumExpenseCents,
    required this.sumIncomeCents,
  });

  final int rowsTotal;
  final int valid;
  final int warning;
  final int duplicate;
  final int skipped;
  final int error;
  final int importable;
  final String? dateMin;
  final String? dateMax;
  final int sumExpenseCents;
  final int sumIncomeCents;

  int get rowsImported => importable;
}

class CsvValidationResult {
  const CsvValidationResult({
    required this.rows,
    required this.blockingIssues,
    this.dateFormat,
    this.numberFormat,
  });

  final List<CsvValidatedRow> rows;
  final List<CsvBlockingIssue> blockingIssues;

  /// Formats actually used for parsing (override or auto-detected).
  final CsvDateFormat? dateFormat;
  final CsvNumberFormat? numberFormat;

  bool get hasBlockingIssues => blockingIssues.isNotEmpty;

  List<CsvValidatedRow> get importableRows => rows
      .where((CsvValidatedRow row) => row.importable)
      .toList(growable: false);

  CsvValidationSummary get summary {
    int valid = 0;
    int warning = 0;
    int duplicate = 0;
    int skipped = 0;
    int error = 0;
    int sumExpense = 0;
    int sumIncome = 0;
    String? dateMin;
    String? dateMax;
    for (final CsvValidatedRow row in rows) {
      switch (row.state) {
        case CsvRowState.valid:
          valid++;
        case CsvRowState.warning:
          warning++;
        case CsvRowState.duplicate:
          duplicate++;
        case CsvRowState.skipped:
          skipped++;
        case CsvRowState.error:
          error++;
      }
      if (row.importable) {
        if (row.date != null) {
          if (dateMin == null || row.date!.compareTo(dateMin) < 0) {
            dateMin = row.date;
          }
          if (dateMax == null || row.date!.compareTo(dateMax) > 0) {
            dateMax = row.date;
          }
        }
        final int cents = row.amountCents ?? 0;
        if (row.type == TransactionType.expense) {
          sumExpense += cents;
        } else if (row.type == TransactionType.income) {
          sumIncome += cents;
        }
      }
    }
    return CsvValidationSummary(
      rowsTotal: rows.length,
      valid: valid,
      warning: warning,
      duplicate: duplicate,
      skipped: skipped,
      error: error,
      importable: valid + warning,
      dateMin: dateMin,
      dateMax: dateMax,
      sumExpenseCents: sumExpense,
      sumIncomeCents: sumIncome,
    );
  }

  bool get canImport => blockingIssues.isEmpty && summary.importable > 0;
}

class CsvValidationRequest {
  const CsvValidationRequest({
    required this.columns,
    required this.dataRecords,
    required this.mapping,
    required this.config,
    required this.accountId,
    required this.today,
    required this.activeCategories,
    required this.lastUsedCategoryIdsByKey,
    required this.activeImportSlots,
    this.ownAccountIbans = const <String>{},
    this.maxRows,
  });

  final List<CsvColumn> columns;
  final List<CsvRecord> dataRecords;
  final CsvImportMapping mapping;
  final CsvParseConfig config;
  final String accountId;

  /// Local today as `YYYY-MM-DD`.
  final String today;
  final List<CsvCategoryOption> activeCategories;
  final Map<String, String?> lastUsedCategoryIdsByKey;
  final Set<String> activeImportSlots;

  /// Normalized stored IBANs of all own accounts (active and archived), used
  /// only to skip rows whose mapped counter-IBAN matches one of them.
  final Set<String> ownAccountIbans;

  /// Preview limit. `null` validates every row.
  final int? maxRows;
}

const Set<String> _expenseDirectionMarkers = <String>{
  'ausgang',
  'ausgabe',
  'debit',
  'soll',
  'outgoing',
  'expense',
  'withdrawal',
  'money out',
};

const Set<String> _incomeDirectionMarkers = <String>{
  'eingang',
  'einnahme',
  'credit',
  'haben',
  'incoming',
  'income',
  'deposit',
  'money in',
};

const List<String> _notBookedStatusMarkers = <String>[
  'vorgemerkt',
  'pending',
  'reverted',
  'declined',
  'cancelled',
  'canceled',
  'failed',
  'storniert',
];

const List<String> _bookedStatusMarkers = <String>[
  'gebucht',
  'booked',
  'completed',
  'settled',
  'ausgeführt',
  'ausgefuehrt',
];

String _trim(String? value) => value?.trim() ?? '';

String? _trimmedOrNull(String? value) {
  final String trimmed = _trim(value);
  return trimmed.isEmpty ? null : trimmed;
}

String _cell(CsvRecord record, int? index) {
  if (index == null || index < 0 || index >= record.fields.length) {
    return '';
  }
  return record.fields[index];
}

List<CsvBlockingIssue> validateCsvMapping(
  CsvImportMapping mapping,
  int columnCount,
) {
  final List<CsvBlockingIssue> issues = <CsvBlockingIssue>[];
  final List<int> indices = <int>[
    if (mapping.dateColumn != null) mapping.dateColumn!,
    if (mapping.valueDateColumn != null) mapping.valueDateColumn!,
    if (mapping.amountColumn != null) mapping.amountColumn!,
    if (mapping.debitColumn != null) mapping.debitColumn!,
    if (mapping.creditColumn != null) mapping.creditColumn!,
    if (mapping.additionalAmountColumn != null) mapping.additionalAmountColumn!,
    if (mapping.title.single != null) mapping.title.single!,
    if (mapping.title.income != null) mapping.title.income!,
    if (mapping.title.expense != null) mapping.title.expense!,
    if (mapping.payee.single != null) mapping.payee.single!,
    if (mapping.payee.income != null) mapping.payee.income!,
    if (mapping.payee.expense != null) mapping.payee.expense!,
    if (mapping.noteColumn != null) mapping.noteColumn!,
    if (mapping.categoryColumn != null) mapping.categoryColumn!,
    if (mapping.currencyColumn != null) mapping.currencyColumn!,
    if (mapping.statusColumn != null) mapping.statusColumn!,
    if (mapping.directionColumn != null) mapping.directionColumn!,
    if (mapping.ownIbanColumn != null) mapping.ownIbanColumn!,
    if (mapping.counterIbanColumn != null) mapping.counterIbanColumn!,
  ];
  if (indices.any((int index) => index < 0 || index >= columnCount)) {
    issues.add(
      const CsvBlockingIssue(
        'mappingInvalid',
        'Die Zuordnung verweist auf eine nicht vorhandene Spalte.',
      ),
    );
  }
  if (mapping.dateColumn == null && mapping.valueDateColumn == null) {
    issues.add(
      const CsvBlockingIssue(
        'dateMappingMissing',
        'Bitte ordne eine Datumsspalte zu.',
      ),
    );
  }
  if (mapping.amountColumn != null &&
      (mapping.debitColumn != null || mapping.creditColumn != null)) {
    issues.add(
      const CsvBlockingIssue(
        'amountMappingConflict',
        'Bitte ordne entweder eine Betragsspalte oder Soll/Haben zu.',
      ),
    );
  } else if (mapping.amountColumn == null &&
      mapping.debitColumn == null &&
      mapping.creditColumn == null) {
    issues.add(
      const CsvBlockingIssue(
        'amountMappingMissing',
        'Bitte ordne eine Betragsspalte oder Soll/Haben zu.',
      ),
    );
  }
  if (!mapping.hasTitleSource) {
    issues.add(
      const CsvBlockingIssue(
        'titleMappingMissing',
        'Bitte ordne eine Bezeichnungsspalte zu.',
      ),
    );
  }
  return issues;
}

String _amountErrorMessage(String code) {
  return switch (code) {
    'amountEmpty' => 'Betrag fehlt.',
    'amountAmbiguous' => 'Zahlenformat ist mehrdeutig.',
    'amountTooManyDecimals' => 'Betrag hat mehr als zwei Nachkommastellen.',
    'amountInconsistentGrouping' =>
      'Inkonsistente Tausendertrennung im Betrag.',
    _ => 'Betrag ist ungültig.',
  };
}

String _statusSkipMessage(String status) {
  if (status.contains('vorgemerkt') || status.contains('pending')) {
    return 'Vorgemerkt – nicht importiert.';
  }
  if (status.contains('storniert') ||
      status.contains('cancelled') ||
      status.contains('canceled')) {
    return 'Storniert – nicht importiert.';
  }
  return 'Status nicht gebucht – nicht importiert.';
}

CsvValidationResult _blockedResult(List<CsvBlockingIssue> issues) {
  return CsvValidationResult(
    rows: const <CsvValidatedRow>[],
    blockingIssues: issues,
  );
}

String? _columnCurrencyCode(List<CsvColumn> columns, int? index) {
  if (index == null || index < 0 || index >= columns.length) {
    return null;
  }
  final CsvColumn column = columns[index];
  return headerCurrencyCode(column.rawName) ?? headerCurrencyCode(column.label);
}

String? _nonEurHeaderCurrency(
  CsvImportMapping mapping,
  List<CsvColumn> columns,
) {
  final List<int?> columnsToCheck = <int?>[
    mapping.amountColumn,
    mapping.debitColumn,
    mapping.creditColumn,
    mapping.additionalAmountColumn,
  ];
  String? found;
  for (final int? index in columnsToCheck) {
    final String? code = _columnCurrencyCode(columns, index);
    if (code != null && code != 'EUR') {
      found ??= code;
    }
  }
  return found;
}

/// Validates all (or the first [CsvValidationRequest.maxRows]) data records.
CsvValidationResult validateCsvRows(
  CsvValidationRequest request, {
  void Function(int processed, int total)? onProgress,
}) {
  final CsvImportMapping mapping = request.mapping;
  final List<CsvBlockingIssue> blockers = validateCsvMapping(
    mapping,
    request.columns.length,
  );
  if (blockers.isNotEmpty) {
    return _blockedResult(blockers);
  }

  final int? limit = request.maxRows;
  final List<CsvRecord> rows = limit == null
      ? request.dataRecords
      : request.dataRecords.take(limit).toList(growable: false);
  final List<CsvRecord> detectionRows = limit == null
      ? request.dataRecords
      : request.dataRecords
            .take(
              limit + 50 < request.dataRecords.length
                  ? limit + 50
                  : request.dataRecords.length,
            )
            .toList(growable: false);

  // Date format detection: prefer the booking date column; fall back to value
  // date only when no booking date column is mapped.
  final int? dateDetectionColumn =
      mapping.dateColumn ?? mapping.valueDateColumn;
  final Iterable<String> dateValues = dateDetectionColumn == null
      ? const <String>[]
      : detectionRows.map(
          (CsvRecord record) => _cell(record, dateDetectionColumn),
        );
  final List<CsvBlockingIssue> formatBlocking = <CsvBlockingIssue>[];
  final CsvDateFormatDetection dateFormatDetection = detectCsvDateFormat(
    dateValues,
    override: request.config.dateFormatOverride,
  );
  if (dateFormatDetection.ambiguous) {
    formatBlocking.add(
      const CsvBlockingIssue(
        'dateFormatAmbiguous',
        'Das Datumsformat ist mehrdeutig. Bitte wähle ein Datumsformat.',
      ),
    );
  }
  final CsvDateFormat? dateFormat = dateFormatDetection.format;

  final List<String> amountValues = <String>[];
  for (final CsvRecord record in detectionRows) {
    if (mapping.amountColumn != null) {
      amountValues.add(_cell(record, mapping.amountColumn));
    } else {
      if (mapping.debitColumn != null) {
        amountValues.add(_cell(record, mapping.debitColumn));
      }
      if (mapping.creditColumn != null) {
        amountValues.add(_cell(record, mapping.creditColumn));
      }
    }
    if (mapping.additionalAmountColumn != null) {
      amountValues.add(_cell(record, mapping.additionalAmountColumn));
    }
  }
  final CsvNumberFormatDetection numberFormatDetection = detectCsvNumberFormat(
    amountValues,
    override: request.config.numberFormatOverride,
  );
  if (numberFormatDetection.ambiguous) {
    formatBlocking.add(
      const CsvBlockingIssue(
        'numberFormatAmbiguous',
        'Das Zahlenformat ist mehrdeutig. Bitte wähle ein Zahlenformat.',
      ),
    );
  }
  if (formatBlocking.isNotEmpty) {
    return _blockedResult(formatBlocking);
  }
  final CsvNumberFormat numberFormat =
      numberFormatDetection.format ?? CsvNumberFormat.decimalComma;

  final Map<String, String> activeByNameKey = <String, String>{};
  final Map<String, String> activeByIdName = <String, String>{};
  final Map<String, CsvCategoryOption> activeById =
      <String, CsvCategoryOption>{};
  for (final CsvCategoryOption category in request.activeCategories) {
    activeByNameKey[normalizeNameKey(category.name)] = category.id;
    activeByIdName[category.id] = category.name;
    activeById[category.id] = category;
  }
  final String? fallbackCategoryId =
      mapping.fallbackCategoryId != null &&
          activeById.containsKey(mapping.fallbackCategoryId)
      ? mapping.fallbackCategoryId
      : null;

  final List<CsvValidatedRow> results = <CsvValidatedRow>[];
  final Map<String, int> occurrenceByHash = <String, int>{};
  final String? headerCurrencyCode = _nonEurHeaderCurrency(
    mapping,
    request.columns,
  );
  onProgress?.call(0, rows.length);

  for (int rowIndex = 0; rowIndex < rows.length; rowIndex++) {
    final CsvRecord record = rows[rowIndex];
    results.add(
      _validateRecord(
        record: record,
        recordIndex: rowIndex,
        expectedColumns: request.columns.length,
        mapping: mapping,
        today: request.today,
        accountId: request.accountId,
        dateFormat: dateFormat,
        numberFormat: numberFormat,
        headerCurrencyCode: headerCurrencyCode,
        activeByNameKey: activeByNameKey,
        activeByIdName: activeByIdName,
        activeById: activeById,
        fallbackCategoryId: fallbackCategoryId,
        lastUsedCategoryIdsByKey: request.lastUsedCategoryIdsByKey,
        activeImportSlots: request.activeImportSlots,
        ownAccountIbans: request.ownAccountIbans,
        occurrenceByHash: occurrenceByHash,
      ),
    );
    if ((rowIndex + 1) % 500 == 0 || rowIndex + 1 == rows.length) {
      onProgress?.call(rowIndex + 1, rows.length);
    }
  }

  return CsvValidationResult(
    rows: results,
    blockingIssues: const <CsvBlockingIssue>[],
    dateFormat: dateFormat,
    numberFormat: numberFormat,
  );
}

CsvValidatedRow _validateRecord({
  required CsvRecord record,
  required int recordIndex,
  required int expectedColumns,
  required CsvImportMapping mapping,
  required String today,
  required String accountId,
  required CsvDateFormat? dateFormat,
  required CsvNumberFormat numberFormat,
  required String? headerCurrencyCode,
  required Map<String, String> activeByNameKey,
  required Map<String, String> activeByIdName,
  required Map<String, CsvCategoryOption> activeById,
  required String? fallbackCategoryId,
  required Map<String, String?> lastUsedCategoryIdsByKey,
  required Set<String> activeImportSlots,
  required Set<String> ownAccountIbans,
  required Map<String, int> occurrenceByHash,
}) {
  final List<CsvRowProblem> problems = <CsvRowProblem>[];
  final String rawExcerpt = truncateRawExcerpt(record.raw);
  CsvValidatedRow build({
    required CsvRowState state,
    String? date,
    TransactionType? type,
    int? amountCents,
    String? title,
    String? payee,
    String? note,
    String? categoryId,
    String? categorySource,
    String? categoryKey,
    String? importHash,
    int? importOccurrence,
  }) {
    return CsvValidatedRow(
      recordIndex: recordIndex,
      rowNumber: record.lineNumber,
      rawExcerpt: rawExcerpt,
      state: state,
      problems: List<CsvRowProblem>.unmodifiable(problems),
      date: date,
      type: type,
      amountCents: amountCents,
      title: title,
      payee: payee,
      note: note,
      categoryId: categoryId,
      categorySource: categorySource,
      categoryKey: categoryKey,
      importHash: importHash,
      importOccurrence: importOccurrence,
    );
  }

  void addProblem(ImportProblemSeverity severity, String code, String message) {
    problems.add(
      CsvRowProblem(severity: severity, code: code, message: message),
    );
  }

  if (record.malformed) {
    addProblem(
      ImportProblemSeverity.error,
      'malformedQuotes',
      'Kaputte Anführungszeichen – Zeile konnte nicht gelesen werden.',
    );
    return build(state: CsvRowState.error);
  }

  final bool trailingEmptyExtra =
      record.fields.length == expectedColumns + 1 &&
      record.fields.last.trim().isEmpty;
  if (record.fields.length != expectedColumns && !trailingEmptyExtra) {
    addProblem(
      ImportProblemSeverity.error,
      'columnCount',
      'Spaltenzahl weicht ab (${record.fields.length} statt $expectedColumns).',
    );
    return build(state: CsvRowState.error);
  }

  // Status classification.
  String statusRaw = '';
  if (mapping.statusColumn != null) {
    statusRaw = _cell(record, mapping.statusColumn).trim().toLowerCase();
  }
  bool statusNotBooked = false;
  bool statusUnknown = false;
  if (statusRaw.isNotEmpty) {
    if (_notBookedStatusMarkers.any(statusRaw.contains)) {
      statusNotBooked = true;
    } else if (!_bookedStatusMarkers.any(statusRaw.contains)) {
      statusUnknown = true;
    }
  }

  String? effectiveDate;
  CsvDateParseResult? bookingResult;
  CsvDateParseResult? valueResult;
  bool usedValueDate = false;

  final String bookingCell = _trim(_cell(record, mapping.dateColumn));
  final String valueCell = _trim(_cell(record, mapping.valueDateColumn));
  if (bookingCell.isNotEmpty) {
    bookingResult = parseCsvDate(bookingCell, format: dateFormat);
    if (bookingResult.isValid) {
      effectiveDate = bookingResult.isoDate;
    }
  } else if (valueCell.isNotEmpty) {
    valueResult = parseCsvDate(valueCell, format: dateFormat);
    if (valueResult.isValid) {
      effectiveDate = valueResult.isoDate;
      usedValueDate = true;
    }
  }

  // Best-effort preview parsing for skipped non-booked rows.
  if (statusNotBooked) {
    problems.add(
      CsvRowProblem(
        severity: ImportProblemSeverity.skipped,
        code: 'statusSkipped',
        message: _statusSkipMessage(statusRaw),
      ),
    );
    // Parse amount/title best effort for preview without adding errors.
    CsvValidatedRow? preview;
    try {
      preview = _parseRowContent(
        record: record,
        mapping: mapping,
        today: today,
        dateFormat: dateFormat,
        numberFormat: numberFormat,
        headerCurrencyCode: headerCurrencyCode,
        activeByNameKey: activeByNameKey,
        activeByIdName: activeByIdName,
        activeById: activeById,
        fallbackCategoryId: fallbackCategoryId,
        lastUsedCategoryIdsByKey: lastUsedCategoryIdsByKey,
        effectiveDate: effectiveDate,
        usedValueDate: usedValueDate,
        statusUnknown: false,
        skipOnly: true,
        problems: problems,
      );
    } on Object {
      preview = null;
    }
    return build(
      state: CsvRowState.skipped,
      date: preview?.date ?? effectiveDate,
      type: preview?.type,
      amountCents: preview?.amountCents,
      title: preview?.title,
      payee: preview?.payee,
      note: preview?.note,
      categoryId: preview?.categoryId,
      categorySource: preview?.categorySource,
      categoryKey: preview?.categoryKey,
    );
  }

  final String? counterIban = normalizeIban(
    _cell(record, mapping.counterIbanColumn),
  );
  if (counterIban != null && ownAccountIbans.contains(counterIban)) {
    problems.add(
      const CsvRowProblem(
        severity: ImportProblemSeverity.skipped,
        code: 'ownTransfer',
        message: 'Umbuchung zwischen eigenen Konten – in v1 manuell erfassen',
      ),
    );
    CsvValidatedRow? preview;
    try {
      preview = _parseRowContent(
        record: record,
        mapping: mapping,
        today: today,
        dateFormat: dateFormat,
        numberFormat: numberFormat,
        headerCurrencyCode: headerCurrencyCode,
        activeByNameKey: activeByNameKey,
        activeByIdName: activeByIdName,
        activeById: activeById,
        fallbackCategoryId: fallbackCategoryId,
        lastUsedCategoryIdsByKey: lastUsedCategoryIdsByKey,
        effectiveDate: effectiveDate,
        usedValueDate: usedValueDate,
        statusUnknown: false,
        skipOnly: true,
        problems: problems,
      );
    } on Object {
      preview = null;
    }
    return build(
      state: CsvRowState.skipped,
      date: preview?.date ?? effectiveDate,
      type: preview?.type,
      amountCents: preview?.amountCents,
      title: preview?.title,
      payee: preview?.payee,
      note: preview?.note,
      categoryId: preview?.categoryId,
      categorySource: preview?.categorySource,
      categoryKey: preview?.categoryKey,
    );
  }

  final CsvValidatedRow parsed = _parseRowContent(
    record: record,
    mapping: mapping,
    today: today,
    dateFormat: dateFormat,
    numberFormat: numberFormat,
    headerCurrencyCode: headerCurrencyCode,
    activeByNameKey: activeByNameKey,
    activeByIdName: activeByIdName,
    activeById: activeById,
    fallbackCategoryId: fallbackCategoryId,
    lastUsedCategoryIdsByKey: lastUsedCategoryIdsByKey,
    effectiveDate: effectiveDate,
    usedValueDate: usedValueDate,
    statusUnknown: statusUnknown,
    skipOnly: false,
    problems: problems,
  );

  // Error / skip state is decided by the severity of the row's problems.
  final bool hasError = problems.any(
    (CsvRowProblem p) => p.severity == ImportProblemSeverity.error,
  );
  final bool hasSkipped = problems.any(
    (CsvRowProblem p) => p.severity == ImportProblemSeverity.skipped,
  );
  if (hasError) {
    return build(
      state: CsvRowState.error,
      date: parsed.date,
      type: parsed.type,
      amountCents: parsed.amountCents,
      title: parsed.title,
      payee: parsed.payee,
      note: parsed.note,
      categoryId: parsed.categoryId,
      categorySource: parsed.categorySource,
      categoryKey: parsed.categoryKey,
    );
  }
  if (hasSkipped) {
    return build(
      state: CsvRowState.skipped,
      date: parsed.date,
      type: parsed.type,
      amountCents: parsed.amountCents,
      title: parsed.title,
      payee: parsed.payee,
      note: parsed.note,
      categoryId: parsed.categoryId,
      categorySource: parsed.categorySource,
      categoryKey: parsed.categoryKey,
    );
  }

  // Duplicate detection uses the content hash and per-file occurrence slot.
  final String hash = computeImportHash(
    accountId: accountId,
    isoDate: parsed.date!,
    signedAmountCents: parsed.signedAmountCents,
    title: parsed.title!,
    payee: parsed.payee,
    note: parsed.note,
  );
  final int occurrence = occurrenceByHash.update(
    hash,
    (int value) => value + 1,
    ifAbsent: () => 0,
  );
  if (activeImportSlots.contains(importSlotKey(hash, occurrence))) {
    addProblem(
      ImportProblemSeverity.duplicate,
      'duplicate',
      'Duplikat – bereits importiert.',
    );
    return build(
      state: CsvRowState.duplicate,
      date: parsed.date,
      type: parsed.type,
      amountCents: parsed.amountCents,
      title: parsed.title,
      payee: parsed.payee,
      note: parsed.note,
      categoryId: parsed.categoryId,
      categorySource: parsed.categorySource,
      categoryKey: parsed.categoryKey,
      importHash: hash,
      importOccurrence: occurrence,
    );
  }
  final bool hasWarning = problems.any(
    (CsvRowProblem p) => p.severity == ImportProblemSeverity.warning,
  );
  return build(
    state: hasWarning ? CsvRowState.warning : CsvRowState.valid,
    date: parsed.date,
    type: parsed.type,
    amountCents: parsed.amountCents,
    title: parsed.title,
    payee: parsed.payee,
    note: parsed.note,
    categoryId: parsed.categoryId,
    categorySource: parsed.categorySource,
    categoryKey: parsed.categoryKey,
    importHash: hash,
    importOccurrence: occurrence,
  );
}

CsvValidatedRow _parseRowContent({
  required CsvRecord record,
  required CsvImportMapping mapping,
  required String today,
  required CsvDateFormat? dateFormat,
  required CsvNumberFormat numberFormat,
  required String? headerCurrencyCode,
  required Map<String, String> activeByNameKey,
  required Map<String, String> activeByIdName,
  required Map<String, CsvCategoryOption> activeById,
  required String? fallbackCategoryId,
  required Map<String, String?> lastUsedCategoryIdsByKey,
  required String? effectiveDate,
  required bool usedValueDate,
  required bool statusUnknown,
  required bool skipOnly,
  required List<CsvRowProblem> problems,
}) {
  void addProblem(ImportProblemSeverity severity, String code, String message) {
    if (skipOnly) {
      return;
    }
    problems.add(
      CsvRowProblem(severity: severity, code: code, message: message),
    );
  }

  // Date validation.
  String? date = effectiveDate;
  if (date == null && !skipOnly) {
    final String bookingCell = _trim(_cell(record, mapping.dateColumn));
    final String valueCell = _trim(_cell(record, mapping.valueDateColumn));
    if (bookingCell.isEmpty && valueCell.isEmpty) {
      addProblem(ImportProblemSeverity.error, 'dateMissing', 'Datum fehlt.');
    } else if (bookingCell.isNotEmpty) {
      final CsvDateParseResult result = parseCsvDate(
        bookingCell,
        format: dateFormat,
      );
      if (!result.isValid) {
        addProblem(
          ImportProblemSeverity.error,
          'dateInvalid',
          'Datum „$bookingCell“ ist ungültig.',
        );
      }
    } else {
      final CsvDateParseResult result = parseCsvDate(
        valueCell,
        format: dateFormat,
      );
      if (!result.isValid) {
        addProblem(
          ImportProblemSeverity.error,
          'dateInvalid',
          'Datum „$valueCell“ ist ungültig.',
        );
      }
    }
  }
  if (skipOnly && date == null) {
    final String bookingCell = _trim(_cell(record, mapping.dateColumn));
    final String valueCell = _trim(_cell(record, mapping.valueDateColumn));
    final String cell = bookingCell.isNotEmpty ? bookingCell : valueCell;
    if (cell.isNotEmpty) {
      final CsvDateParseResult result = parseCsvDate(cell, format: dateFormat);
      if (result.isValid) {
        date = result.isoDate;
      }
    }
  }
  if (date != null && date.compareTo(today) > 0) {
    addProblem(
      ImportProblemSeverity.error,
      'futureDate',
      'Datum liegt in der Zukunft.',
    );
  }
  if (usedValueDate && date != null) {
    addProblem(
      ImportProblemSeverity.warning,
      'valueDateUsed',
      'Wertstellung statt Buchungstag verwendet.',
    );
  }
  if (statusUnknown) {
    addProblem(
      ImportProblemSeverity.warning,
      'statusUnknown',
      'Status unbekannt – wird importiert.',
    );
  }

  // Currency column/header check before amount parsing.
  String? currencySkipCode;
  if (mapping.currencyColumn != null) {
    final String raw = _cell(record, mapping.currencyColumn).trim();
    if (raw.isNotEmpty) {
      final String normalized = raw
          .replaceAll('€', '')
          .replaceAll(' ', '')
          .toUpperCase();
      if (normalized.isNotEmpty && normalized != 'EUR') {
        currencySkipCode = normalized;
      }
    }
  }
  if (headerCurrencyCode != null && headerCurrencyCode != 'EUR') {
    currencySkipCode ??= headerCurrencyCode;
  }
  if (currencySkipCode != null) {
    if (!skipOnly) {
      problems.add(
        CsvRowProblem(
          severity: ImportProblemSeverity.skipped,
          code: 'currencyNotEur',
          message: 'Nicht-EUR ($currencySkipCode) wird nicht importiert.',
        ),
      );
    }
    return CsvValidatedRow(
      recordIndex: 0,
      rowNumber: record.lineNumber,
      rawExcerpt: truncateRawExcerpt(record.raw),
      state: CsvRowState.skipped,
      problems: const <CsvRowProblem>[],
      date: date,
    );
  }

  String? directionMarker;
  if (mapping.directionColumn != null) {
    directionMarker = _trim(_cell(record, mapping.directionColumn))
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
  }
  bool? directionMarkerIncome;
  if (directionMarker != null && directionMarker.isNotEmpty) {
    if (_expenseDirectionMarkers.contains(directionMarker)) {
      directionMarkerIncome = false;
    } else if (_incomeDirectionMarkers.contains(directionMarker)) {
      directionMarkerIncome = true;
    } else {
      addProblem(
        ImportProblemSeverity.warning,
        'directionUnknown',
        'Richtung unbekannt – Vorzeichen entscheidet.',
      );
    }
  }

  TransactionType? type;
  int? amountCents;
  String? rowCurrencyCode;

  void reportAmountError(CsvAmountParseResult result) {
    final String code = result.errorCode ?? 'amountInvalid';
    addProblem(ImportProblemSeverity.error, code, _amountErrorMessage(code));
  }

  void captureAmountCurrency(CsvAmountParseResult result) {
    if (result.currencyCode != null && result.currencyCode != 'EUR') {
      rowCurrencyCode ??= result.currencyCode;
    }
  }

  int addAdditionalAmount(int baseCents) {
    final int? column = mapping.additionalAmountColumn;
    if (column == null) {
      return baseCents;
    }
    final String cell = _trim(_cell(record, column));
    if (cell.isEmpty) {
      return baseCents;
    }
    final CsvAmountParseResult additional = parseCsvAmount(
      cell,
      format: numberFormat,
    );
    captureAmountCurrency(additional);
    if (!additional.isValid) {
      reportAmountError(additional);
      return baseCents;
    }
    return baseCents + additional.cents!;
  }

  void skipZeroAmount() {
    if (skipOnly) {
      return;
    }
    problems.add(
      const CsvRowProblem(
        severity: ImportProblemSeverity.skipped,
        code: 'zeroAmount',
        message: 'Kein Umsatz (0,00).',
      ),
    );
  }

  if (mapping.amountColumn != null) {
    final String amountCell = _trim(_cell(record, mapping.amountColumn));
    if (amountCell.isEmpty) {
      addProblem(ImportProblemSeverity.error, 'amountMissing', 'Betrag fehlt.');
    } else {
      final CsvAmountParseResult result = parseCsvAmount(
        amountCell,
        format: numberFormat,
      );
      captureAmountCurrency(result);
      if (!result.isValid) {
        reportAmountError(result);
      } else {
        int signedSum = addAdditionalAmount(result.cents!);
        if (mapping.invertSign) {
          signedSum = -signedSum;
        }
        if (signedSum == 0) {
          skipZeroAmount();
        } else {
          if (directionMarkerIncome != null) {
            final bool signSaysIncome = signedSum > 0;
            if (signSaysIncome != directionMarkerIncome) {
              addProblem(
                ImportProblemSeverity.warning,
                'directionContradictsSign',
                'Richtung widerspricht dem Vorzeichen – Richtung gilt.',
              );
            }
            type = directionMarkerIncome
                ? TransactionType.income
                : TransactionType.expense;
          } else {
            type = signedSum < 0
                ? TransactionType.expense
                : TransactionType.income;
          }
          amountCents = signedSum.abs();
        }
      }
    }
  } else {
    final String debitCell = _trim(_cell(record, mapping.debitColumn));
    final String creditCell = _trim(_cell(record, mapping.creditColumn));
    if (debitCell.isEmpty && creditCell.isEmpty) {
      addProblem(ImportProblemSeverity.error, 'amountMissing', 'Betrag fehlt.');
    } else {
      CsvAmountParseResult? debitResult;
      CsvAmountParseResult? creditResult;
      if (debitCell.isNotEmpty) {
        debitResult = parseCsvAmount(debitCell, format: numberFormat);
        captureAmountCurrency(debitResult);
        if (!debitResult.isValid) {
          reportAmountError(debitResult);
        }
      }
      if (creditCell.isNotEmpty) {
        creditResult = parseCsvAmount(creditCell, format: numberFormat);
        captureAmountCurrency(creditResult);
        if (!creditResult.isValid) {
          reportAmountError(creditResult);
        }
      }
      if (debitResult != null &&
          creditResult != null &&
          debitResult.isValid &&
          creditResult.isValid &&
          debitResult.cents != 0 &&
          creditResult.cents != 0) {
        addProblem(
          ImportProblemSeverity.error,
          'bothDebitCredit',
          'Soll und Haben sind gleichzeitig gefüllt.',
        );
      } else {
        int? baseCents;
        TransactionType? splitType;
        if (debitResult?.isValid == true &&
            debitResult!.cents != 0 &&
            creditResult?.isValid != false) {
          baseCents = debitResult.cents;
          splitType = TransactionType.expense;
        } else if (creditResult?.isValid == true &&
            creditResult!.cents != 0 &&
            debitResult?.isValid != false) {
          baseCents = creditResult.cents;
          splitType = TransactionType.income;
        } else if ((debitResult?.isValid == true && debitResult!.cents == 0) ||
            (creditResult?.isValid == true && creditResult!.cents == 0)) {
          skipZeroAmount();
        }
        if (baseCents != null) {
          final int signedSum = addAdditionalAmount(baseCents);
          if (signedSum == 0) {
            skipZeroAmount();
          } else {
            type = splitType;
            amountCents = signedSum.abs();
          }
        }
      }
    }
  }

  if (rowCurrencyCode != null) {
    if (!skipOnly) {
      problems.add(
        CsvRowProblem(
          severity: ImportProblemSeverity.skipped,
          code: 'currencyNotEur',
          message: 'Nicht-EUR ($rowCurrencyCode) wird nicht importiert.',
        ),
      );
    }
    return CsvValidatedRow(
      recordIndex: 0,
      rowNumber: record.lineNumber,
      rawExcerpt: truncateRawExcerpt(record.raw),
      state: CsvRowState.skipped,
      problems: const <CsvRowProblem>[],
      date: date,
      type: type,
      amountCents: amountCents,
    );
  }

  String resolveDirectional(
    DirectionalColumnMapping columnMapping, {
    required String fieldName,
  }) {
    if (!columnMapping.hasDirectionalSources) {
      return _trim(_cell(record, columnMapping.single));
    }
    if (directionMarkerIncome != null) {
      final int? column = directionMarkerIncome
          ? columnMapping.income
          : columnMapping.expense;
      return _trim(_cell(record, column));
    }
    final String fallback = _trim(_cell(record, columnMapping.single));
    if (fallback.isNotEmpty) {
      return fallback;
    }
    if (mapping.directionColumn == null && type != null) {
      final int? column = type == TransactionType.income
          ? columnMapping.income
          : columnMapping.expense;
      final String directional = _trim(_cell(record, column));
      if (directional.isNotEmpty) {
        return directional;
      }
    }
    addProblem(
      ImportProblemSeverity.warning,
      'directionMissingForColumns',
      'Richtung fehlt – $fieldName bleibt leer.',
    );
    return '';
  }

  final String titleRaw = resolveDirectional(
    mapping.title,
    fieldName: 'Bezeichnung',
  );
  final String payeeRaw = resolveDirectional(
    mapping.payee,
    fieldName: 'Empfänger',
  );
  final String noteRaw = _trim(_cell(record, mapping.noteColumn));
  String? payee = _trimmedOrNull(payeeRaw);
  String? note = _trimmedOrNull(noteRaw);

  String title = titleRaw;
  if (title.isEmpty) {
    if (payee != null) {
      title = payee;
      addProblem(
        ImportProblemSeverity.warning,
        'titleFromPayee',
        'Bezeichnung aus Empfänger übernommen.',
      );
    } else if (note != null) {
      title = note;
      addProblem(
        ImportProblemSeverity.warning,
        'titleFromNote',
        'Bezeichnung aus Notiz übernommen.',
      );
    } else {
      addProblem(
        ImportProblemSeverity.error,
        'titleMissing',
        'Bezeichnung fehlt.',
      );
    }
  }

  // Category resolution.
  String? categoryId;
  String? categorySource;
  final String csvCategory = _trim(_cell(record, mapping.categoryColumn));
  if (csvCategory.isNotEmpty) {
    final String? found = activeByNameKey[normalizeNameKey(csvCategory)];
    if (found != null) {
      categoryId = found;
      categorySource = 'csv';
    } else {
      addProblem(
        ImportProblemSeverity.warning,
        'categoryUnknown',
        'Kategorie „$csvCategory“ existiert nicht – wird ignoriert.',
      );
    }
  }
  final String categoryKey = normalizeLastUsedKey(
    payee != null && payee.isNotEmpty ? payee : title,
  );
  if (categoryId == null && categoryKey.isNotEmpty) {
    final String? lastUsed = lastUsedCategoryIdsByKey[categoryKey];
    if (lastUsed != null && activeById.containsKey(lastUsed)) {
      categoryId = lastUsed;
      categorySource = 'lastUsed';
    }
  }
  if (categoryId == null && fallbackCategoryId != null) {
    categoryId = fallbackCategoryId;
    categorySource = 'fallback';
  }

  if (skipOnly) {
    return CsvValidatedRow(
      recordIndex: 0,
      rowNumber: record.lineNumber,
      rawExcerpt: truncateRawExcerpt(record.raw),
      state: CsvRowState.valid,
      problems: const <CsvRowProblem>[],
      date: date,
      type: type,
      amountCents: amountCents,
      title: title.isEmpty ? null : title,
      payee: payee,
      note: note,
      categoryId: categoryId,
      categorySource: categorySource,
      categoryKey: categoryKey,
    );
  }

  return CsvValidatedRow(
    recordIndex: 0,
    rowNumber: record.lineNumber,
    rawExcerpt: truncateRawExcerpt(record.raw),
    state: CsvRowState.valid,
    problems: const <CsvRowProblem>[],
    date: date,
    type: type,
    amountCents: amountCents,
    title: title.isEmpty ? null : title,
    payee: payee,
    note: note,
    categoryId: categoryId,
    categorySource: categorySource,
    categoryKey: categoryKey,
  );
}

/// Builds transaction entities for all importable rows, applying optional
/// per-row category corrections keyed by [CsvValidatedRow.recordIndex].
List<Transaction> buildImportedTransactions({
  required CsvValidationResult result,
  required String batchId,
  required String accountId,
  required String Function() idGenerator,
  Map<int, String?> categoryOverrides = const <int, String?>{},
}) {
  final List<Transaction> transactions = <Transaction>[];
  for (final CsvValidatedRow row in result.rows) {
    if (!row.importable) {
      continue;
    }
    final String? categoryId = categoryOverrides.containsKey(row.recordIndex)
        ? categoryOverrides[row.recordIndex]
        : row.categoryId;
    transactions.add(
      Transaction(
        id: idGenerator(),
        type: row.type!,
        amountCents: row.amountCents!,
        occurredAt: '${row.date}T00:00',
        accountId: accountId,
        categoryId: categoryId,
        title: row.title!,
        payee: row.payee,
        note: row.note,
        importBatchId: batchId,
        importHash: row.importHash,
        importOccurrence: row.importOccurrence,
      ),
    );
  }
  return transactions;
}

List<ImportProblem> buildImportProblems({
  required CsvValidationResult result,
  required String batchId,
  required String Function() idGenerator,
}) {
  final List<ImportProblem> problems = <ImportProblem>[];
  for (final CsvValidatedRow row in result.rows) {
    for (final CsvRowProblem problem in row.problems) {
      problems.add(
        ImportProblem(
          id: idGenerator(),
          importBatchId: batchId,
          rowNumber: row.rowNumber,
          severity: problem.severity,
          code: problem.code,
          message: problem.message,
          rawExcerpt: row.rawExcerpt,
        ),
      );
    }
  }
  return problems;
}

String activeCategoryLabel(
  String? categoryId,
  Map<String, CsvCategoryOption> categories,
) {
  if (categoryId == null) {
    return 'Ohne Kategorie';
  }
  return categories[categoryId]?.name ?? 'Ohne Kategorie';
}

String resolvedCategoryIdFor(CsvValidatedRow row, Map<int, String?> overrides) {
  return overrides.containsKey(row.recordIndex)
      ? (overrides[row.recordIndex] ?? '')
      : (row.categoryId ?? '');
}
