import 'csv_amount_parser.dart';
import 'csv_date_parser.dart';
import 'csv_models.dart';
import 'csv_parser.dart';

/// Header matching normalization (lowercase, umlauts to ae/oe/ue/ss,
/// punctuation/whitespace collapsed).
String normalizeHeaderName(String value) {
  String text = value.toLowerCase();
  text = text
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue')
      .replaceAll('ß', 'ss')
      .replaceAll('€', ' eur ');
  text = text.replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
  return text.trim().replaceAll(RegExp(r'\s+'), ' ');
}

const List<String> _dateSynonyms = <String>[
  'buchungstag',
  'buchungsdatum',
  'buchung',
  'datum',
  'booking date',
  'date',
  'transaktionsdatum',
  'completed date',
];

const List<String> _valueDateSynonyms = <String>[
  'wertstellung',
  'wertstellungsdatum',
  'valuta',
  'valutadatum',
  'value date',
  'wert',
];

const List<String> _amountPrimarySynonyms = <String>[
  'betrag',
  'betrag eur',
  'amount',
  'amount eur',
  'umsatz',
];

const List<String> _amountFallbackSynonyms = <String>['wert'];

const List<String> _debitSynonyms = <String>[
  'soll',
  'debit',
  'ausgaben',
  'money out',
  'withdrawal',
];

const List<String> _creditSynonyms = <String>[
  'haben',
  'credit',
  'einnahmen',
  'money in',
  'deposit',
];

const List<String> _payeeSingles = <String>[
  'auftraggeber empfaenger',
  'beguenstigter zahlungspflichtiger',
  'beguenstigter auftraggeber',
  'name zahlungsbeteiligter',
  'partner name',
  'payee',
  'description',
];

const List<String> _payeeFallbackSingles = <String>['sender', 'empfaenger'];

const List<String> _payeeDirectionalIncome = <String>[
  'zahlungspflichtige r',
  'sender',
  'auftraggeber',
];

const List<String> _payeeDirectionalExpense = <String>[
  'zahlungsempfaenger in',
  'empfaenger',
  'beguenstigter',
];

const List<String> _titleSynonyms = <String>[
  'bezeichnung',
  'titel',
  'beschreibung',
  'description',
];

const List<String> _titleFallbackSynonyms = <String>['buchungstext'];

const List<String> _noteSynonyms = <String>[
  'verwendungszweck',
  'payment reference',
  'reference',
  'memo',
  'description',
  'notiz',
];

const List<String> _categorySynonyms = <String>['kategorie', 'category'];

const List<String> _currencySynonyms = <String>['waehrung', 'currency'];

const List<String> _statusSynonyms = <String>[
  'status',
  'info',
  'state',
  'gekennzeichneter umsatz',
];

const List<String> _directionSynonyms = <String>[
  'umsatztyp',
  'richtung',
  'direction',
];

const List<String> _additionalAmountSynonyms = <String>[
  'fee',
  'zusatzbetrag',
  'additional amount',
];

const List<String> _ownIbanSynonyms = <String>[
  'auftragskonto',
  'iban auftragskonto',
  'iban kontoinhaber',
];

const List<String> _counterIbanSynonyms = <String>[
  'kontonummer iban',
  'iban zahlungsbeteiligter',
  'partner iban',
  'iban kontonummer',
  'gegen iban',
  'account number',
  'iban',
];

const List<String> _knownOtherSynonyms = <String>[
  'auftragskonto',
  'iban auftragskonto',
  'iban kontoinhaber',
  'kontonummer iban',
  'iban zahlungsbeteiligter',
  'partner iban',
  'account number',
  'iban',
  'kundenreferenz',
  'kundenreferenz end to end',
  'end to end',
  'mandatsreferenz',
  'glaeubiger id',
  'transaction id',
];

final Set<String> _allKnownSynonymSet = <String>{
  ..._dateSynonyms,
  ..._valueDateSynonyms,
  ..._amountPrimarySynonyms,
  ..._amountFallbackSynonyms,
  ..._debitSynonyms,
  ..._creditSynonyms,
  ..._payeeSingles,
  ..._payeeFallbackSingles,
  ..._payeeDirectionalIncome,
  ..._payeeDirectionalExpense,
  ..._titleSynonyms,
  ..._titleFallbackSynonyms,
  ..._noteSynonyms,
  ..._categorySynonyms,
  ..._currencySynonyms,
  ..._statusSynonyms,
  ..._directionSynonyms,
  ..._additionalAmountSynonyms,
  ..._knownOtherSynonyms,
};

bool isKnownHeaderName(String value) {
  final String normalized = normalizeHeaderName(value);
  return normalized.isNotEmpty && _allKnownSynonymSet.contains(normalized);
}

int headerSynonymScore(List<String> fields) {
  int score = 0;
  for (final String field in fields) {
    if (isKnownHeaderName(field)) {
      score++;
    }
  }
  return score;
}

class CsvHeaderDetection {
  const CsvHeaderDetection({
    required this.recordIndex,
    required this.confident,
    required this.synonymScore,
  });

  final int recordIndex;
  final bool confident;
  final int synonymScore;
}

bool _plausibleDateCell(String value) {
  final CsvDateParseResult result = parseCsvDate(value);
  return result.isValid;
}

bool _plausibleAmountCell(String value) {
  if (value.trim().isEmpty) {
    return false;
  }
  final CsvAmountParseResult result = parseCsvAmount(value);
  if (result.isValid || result.errorCode == 'amountAmbiguous') {
    return true;
  }
  return RegExp(r"^[0-9.,' ]+$").hasMatch(value.trim()) &&
      RegExp(r'[0-9]').hasMatch(value.trim());
}

bool _rowLooksLikeData(List<String> fields) {
  bool hasDate = false;
  bool hasAmount = false;
  for (final String field in fields) {
    if (!hasDate && _plausibleDateCell(field)) {
      hasDate = true;
    }
    if (!hasAmount && _plausibleAmountCell(field)) {
      hasAmount = true;
    }
    if (hasDate && hasAmount) {
      return true;
    }
  }
  return false;
}

/// Detects the header row among the first 30 non-empty records.
CsvHeaderDetection detectHeaderRecord(List<CsvRecord> records) {
  final int scanCount = records.length > 30 ? 30 : records.length;
  int? bestIndex;
  int bestScore = -1;
  int bestSyn = 0;
  bool bestConfident = false;

  for (int i = 0; i < scanCount; i++) {
    final CsvRecord candidate = records[i];
    if (candidate.malformed) {
      continue;
    }
    final int syn = headerSynonymScore(candidate.fields);
    if (syn == 0) {
      continue;
    }
    final int width = candidate.fields.length;
    int consistentFollowers = 0;
    int parseableFollowers = 0;
    for (
      int j = i + 1;
      j < records.length && j <= i + 5 && consistentFollowers < 5;
      j++
    ) {
      final CsvRecord follower = records[j];
      if (follower.malformed || follower.fields.length != width) {
        continue;
      }
      consistentFollowers++;
      if (_rowLooksLikeData(follower.fields)) {
        parseableFollowers++;
      }
    }
    final bool confident = syn >= 3 || (syn >= 2 && parseableFollowers >= 1);
    final int score =
        syn * 100 + parseableFollowers * 20 + consistentFollowers * 5;
    if (confident &&
        (!bestConfident ||
            score > bestScore ||
            (score == bestScore && i < (bestIndex ?? i)))) {
      bestIndex = i;
      bestScore = score;
      bestSyn = syn;
      bestConfident = true;
    } else if (!bestConfident && bestIndex == null && syn >= 2) {
      bestIndex = i;
      bestScore = score;
      bestSyn = syn;
    }
  }

  if (bestConfident && bestIndex != null) {
    return CsvHeaderDetection(
      recordIndex: bestIndex,
      confident: true,
      synonymScore: bestSyn,
    );
  }

  // No clear synonym threshold: suggest the first full row (the row with the
  // most filled cells among the first 30), keeping the earliest on ties.
  int fallbackIndex = 0;
  int fallbackFilled = -1;
  for (int i = 0; i < scanCount; i++) {
    final CsvRecord record = records[i];
    if (record.malformed) {
      continue;
    }
    final int filled = record.fields
        .where((String field) => field.trim().isNotEmpty)
        .length;
    if (filled > fallbackFilled) {
      fallbackFilled = filled;
      fallbackIndex = i;
    }
  }
  return CsvHeaderDetection(
    recordIndex: fallbackIndex,
    confident: false,
    synonymScore: fallbackFilled < 0 ? 0 : bestSyn,
  );
}

int? _findColumn(
  List<CsvColumn> columns,
  List<String> synonyms, {
  bool contains = false,
}) {
  for (final String synonym in synonyms) {
    for (final CsvColumn column in columns) {
      final String normalized = normalizeHeaderName(column.rawName);
      if (normalized == synonym || (contains && normalized.contains(synonym))) {
        return column.index;
      }
    }
  }
  return null;
}

/// Builds the default mapping from header synonyms. Every field remains
/// editable by the user; nothing is enforced here.
CsvImportMapping autoMapCsvColumns(List<CsvColumn> columns) {
  final int? date = _findColumn(columns, _dateSynonyms);
  int? valueDate = _findColumn(columns, _valueDateSynonyms);
  if (valueDate == date) {
    valueDate = null;
  }

  final int? debit = _findColumn(columns, _debitSynonyms);
  final int? credit = _findColumn(columns, _creditSynonyms);
  final bool split = debit != null && credit != null;
  int? amount;
  if (!split) {
    amount = _findColumn(columns, _amountPrimarySynonyms);
    amount ??= _findColumn(columns, _amountFallbackSynonyms);
  }

  final int? direction = _findColumn(columns, _directionSynonyms);
  final int? directionalIncome = _findColumn(columns, _payeeDirectionalIncome);
  final int? directionalExpense = _findColumn(
    columns,
    _payeeDirectionalExpense,
  );
  final int? payeeSinglePrimary = _findColumn(columns, _payeeSingles);
  final int? titleSinglePrimary = _findColumn(columns, _titleSynonyms);
  final int? titleSingleFallback = _findColumn(columns, _titleFallbackSynonyms);
  final int? note = _findColumn(columns, _noteSynonyms);

  final bool directional =
      directionalIncome != null &&
      directionalExpense != null &&
      directionalIncome != directionalExpense;
  final int? payeeSingle =
      payeeSinglePrimary ??
      (!directional ? _findColumn(columns, _payeeFallbackSingles) : null);

  DirectionalColumnMapping titleMapping;
  DirectionalColumnMapping payeeMapping;
  if (directional) {
    final int? singleFallback = titleSinglePrimary;
    titleMapping = DirectionalColumnMapping(
      single: singleFallback,
      income: directionalIncome,
      expense: directionalExpense,
    );
    payeeMapping = DirectionalColumnMapping(
      single: singleFallback,
      income: directionalIncome,
      expense: directionalExpense,
    );
  } else {
    final int? titleSource =
        titleSinglePrimary ?? payeeSingle ?? titleSingleFallback ?? note;
    titleMapping = DirectionalColumnMapping(single: titleSource);
    payeeMapping = DirectionalColumnMapping(single: payeeSingle);
  }

  return CsvImportMapping(
    dateColumn: date,
    valueDateColumn: valueDate,
    amountColumn: amount,
    debitColumn: split ? debit : null,
    creditColumn: split ? credit : null,
    additionalAmountColumn: _findColumn(
      columns,
      _additionalAmountSynonyms,
      contains: true,
    ),
    title: titleMapping,
    payee: payeeMapping,
    noteColumn: note,
    categoryColumn: _findColumn(columns, _categorySynonyms),
    currencyColumn: _findColumn(columns, _currencySynonyms),
    statusColumn: _findColumn(columns, _statusSynonyms),
    directionColumn: direction,
    ownIbanColumn: _findColumn(columns, _ownIbanSynonyms),
    counterIbanColumn: _findColumn(columns, _counterIbanSynonyms),
  );
}
