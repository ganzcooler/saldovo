enum CsvNumberFormat { decimalComma, decimalDot }

extension CsvNumberFormatLabel on CsvNumberFormat {
  String get pattern => switch (this) {
    CsvNumberFormat.decimalComma => '1.234,56',
    CsvNumberFormat.decimalDot => '1,234.56',
  };
}

class CsvNumberFormatDetection {
  const CsvNumberFormatDetection({
    this.format,
    this.ambiguous = false,
    this.errorCode,
  });

  final CsvNumberFormat? format;
  final bool ambiguous;
  final String? errorCode;
}

class CsvAmountParseResult {
  const CsvAmountParseResult.valid(this.cents, {this.currencyCode})
    : errorCode = null;

  const CsvAmountParseResult.error(this.errorCode, {this.currencyCode})
    : cents = null;

  final int? cents;
  final String? errorCode;

  /// Non-null when the cell itself named a non-EUR currency (e.g. `USD`/`$`).
  final String? currencyCode;

  bool get isValid => errorCode == null;
}

class _CleanedAmount {
  const _CleanedAmount({
    required this.core,
    required this.negative,
    this.currencyCode,
    this.errorCode,
  });

  final String core;
  final bool negative;
  final String? currencyCode;
  final String? errorCode;
}

const Map<String, String> _currencySymbols = <String, String>{
  r'$': 'USD',
  '£': 'GBP',
  '¥': 'JPY',
  '₹': 'INR',
  '₽': 'RUB',
  '₩': 'KRW',
};

final RegExp _letters = RegExp(r'[A-Za-z]+');
final RegExp _digitsOnly = RegExp(r'^[0-9]+$');

String _normalizeSpaces(String value) {
  return value.replaceAll('\u00A0', ' ').replaceAll('\u202F', ' ');
}

_CleanedAmount _cleanAmount(String input) {
  String text = _normalizeSpaces(input).trim();
  if (text.isEmpty) {
    return const _CleanedAmount(
      core: '',
      negative: false,
      errorCode: 'amountEmpty',
    );
  }

  bool negative = false;
  if (text.startsWith('(') || text.endsWith(')')) {
    if (!(text.startsWith('(') && text.endsWith(')'))) {
      return const _CleanedAmount(
        core: '',
        negative: false,
        errorCode: 'amountInvalid',
      );
    }
    negative = true;
    text = text.substring(1, text.length - 1).trim();
    if (text.contains('(') || text.contains(')')) {
      return const _CleanedAmount(
        core: '',
        negative: false,
        errorCode: 'amountInvalid',
      );
    }
  }

  if (text.endsWith('-')) {
    negative = true;
    text = text.substring(0, text.length - 1).trim();
  }
  if (text.startsWith('-')) {
    negative = true;
    text = text.substring(1).trim();
  } else if (text.startsWith('+')) {
    text = text.substring(1).trim();
  }

  String? currencyCode;
  text = text.replaceAll(RegExp('€'), ' ');
  text = text.replaceAll(RegExp('eur', caseSensitive: false), ' ');
  for (final MapEntry<String, String> entry in _currencySymbols.entries) {
    if (text.contains(entry.key)) {
      currencyCode ??= entry.value;
      text = text.replaceAll(entry.key, ' ');
    }
  }
  final Iterable<RegExpMatch> letterMatches = _letters.allMatches(text);
  for (final RegExpMatch match in letterMatches) {
    final String token = match.group(0)!.toUpperCase();
    if (token == 'EUR') {
      continue;
    }
    currencyCode ??= token;
  }
  text = text.replaceAll(_letters, ' ').trim();

  // A sign may have been attached to a currency-prefixed value (e.g. € -4,50).
  if (text.endsWith('-')) {
    negative = true;
    text = text.substring(0, text.length - 1).trim();
  }
  if (text.startsWith('-')) {
    negative = true;
    text = text.substring(1).trim();
  } else if (text.startsWith('+')) {
    text = text.substring(1).trim();
  }

  if (text.isEmpty) {
    return const _CleanedAmount(
      core: '',
      negative: false,
      errorCode: 'amountInvalid',
    );
  }
  if (!RegExp(r"^[0-9.,' ]+$").hasMatch(text)) {
    return _CleanedAmount(
      core: '',
      negative: negative,
      currencyCode: currencyCode,
      errorCode: 'amountInvalid',
    );
  }
  // Leading/trailing whitespace is not a grouping separator.
  text = text.trim();
  if (text.isEmpty || !RegExp(r'[0-9]').hasMatch(text)) {
    return _CleanedAmount(
      core: '',
      negative: negative,
      currencyCode: currencyCode,
      errorCode: 'amountInvalid',
    );
  }
  return _CleanedAmount(
    core: text,
    negative: negative,
    currencyCode: currencyCode,
  );
}

({int dots, int commas, int digitsAfterLastDot, int digitsAfterLastComma})
_separatorStats(String core) {
  final int dots = '.'.allMatches(core).length;
  final int commas = ','.allMatches(core).length;
  int afterDot = 0;
  if (dots > 0) {
    final String tail = core.substring(core.lastIndexOf('.') + 1);
    afterDot = RegExp(r'[0-9]').allMatches(tail).length;
  }
  int afterComma = 0;
  if (commas > 0) {
    final String tail = core.substring(core.lastIndexOf(',') + 1);
    afterComma = RegExp(r'[0-9]').allMatches(tail).length;
  }
  return (
    dots: dots,
    commas: commas,
    digitsAfterLastDot: afterDot,
    digitsAfterLastComma: afterComma,
  );
}

CsvNumberFormatDetection detectCsvNumberFormat(
  Iterable<String> rawValues, {
  CsvNumberFormat? override,
}) {
  if (override != null) {
    return CsvNumberFormatDetection(format: override);
  }
  bool commaDecimalSignal = false;
  bool dotDecimalSignal = false;
  bool ambiguousSingleGroup = false;
  bool sawCommaOnly = false;
  bool sawDotOnly = false;

  for (final String raw in rawValues) {
    final _CleanedAmount cleaned = _cleanAmount(raw);
    if (cleaned.errorCode != null || cleaned.core.isEmpty) {
      continue;
    }
    final ({
      int dots,
      int commas,
      int digitsAfterLastDot,
      int digitsAfterLastComma,
    })
    stats = _separatorStats(cleaned.core);
    if (stats.dots > 0 && stats.commas > 0) {
      if (cleaned.core.lastIndexOf(',') > cleaned.core.lastIndexOf('.')) {
        commaDecimalSignal = true;
      } else {
        dotDecimalSignal = true;
      }
      continue;
    }
    if (stats.commas > 0) {
      sawCommaOnly = true;
      if (stats.commas > 1) {
        dotDecimalSignal = true;
      } else if (stats.digitsAfterLastComma >= 1 &&
          stats.digitsAfterLastComma <= 2) {
        commaDecimalSignal = true;
      } else if (stats.digitsAfterLastComma > 3) {
        commaDecimalSignal = true;
      } else if (stats.digitsAfterLastComma == 3) {
        ambiguousSingleGroup = true;
      }
      continue;
    }
    if (stats.dots > 0) {
      sawDotOnly = true;
      if (stats.dots > 1) {
        commaDecimalSignal = true;
      } else if (stats.digitsAfterLastDot >= 1 &&
          stats.digitsAfterLastDot <= 2) {
        dotDecimalSignal = true;
      } else if (stats.digitsAfterLastDot > 3) {
        dotDecimalSignal = true;
      } else if (stats.digitsAfterLastDot == 3) {
        ambiguousSingleGroup = true;
      }
    }
  }

  if (commaDecimalSignal && dotDecimalSignal) {
    return const CsvNumberFormatDetection(
      ambiguous: true,
      errorCode: 'numberFormatAmbiguous',
    );
  }
  if (commaDecimalSignal) {
    return const CsvNumberFormatDetection(format: CsvNumberFormat.decimalComma);
  }
  if (dotDecimalSignal) {
    return const CsvNumberFormatDetection(format: CsvNumberFormat.decimalDot);
  }
  if (ambiguousSingleGroup) {
    // A column mixing single explicit-decimal values with isolated
    // three-digit groups is ambiguous. In the observed T17 case the decimal
    // value supplied a signal above, so only truly isolated groups land here.
    if (sawCommaOnly || sawDotOnly) {
      return const CsvNumberFormatDetection(
        ambiguous: true,
        errorCode: 'numberFormatAmbiguous',
      );
    }
  }
  return const CsvNumberFormatDetection(format: CsvNumberFormat.decimalComma);
}

CsvAmountParseResult _parseCleaned(
  _CleanedAmount cleaned,
  CsvNumberFormat format,
) {
  final String decSep = format == CsvNumberFormat.decimalComma ? ',' : '.';
  final String groupingSep = format == CsvNumberFormat.decimalComma ? '.' : ',';
  final String core = cleaned.core;

  final int decCount = decSep.allMatches(core).length;
  if (decCount > 1) {
    return CsvAmountParseResult.error(
      'amountInconsistentGrouping',
      currencyCode: cleaned.currencyCode,
    );
  }
  String integerPart;
  String fractionPart;
  if (decCount == 1) {
    final int index = core.indexOf(decSep);
    integerPart = core.substring(0, index);
    fractionPart = core.substring(index + 1);
    if (fractionPart.isEmpty ||
        !_digitsOnly.hasMatch(fractionPart) ||
        fractionPart.length > 2) {
      return CsvAmountParseResult.error(
        fractionPart.length > 2 && _digitsOnly.hasMatch(fractionPart)
            ? 'amountTooManyDecimals'
            : 'amountInvalid',
        currencyCode: cleaned.currencyCode,
      );
    }
  } else {
    integerPart = core;
    fractionPart = '';
  }

  if (integerPart.isEmpty) {
    integerPart = '0';
  }

  // Validate grouping separators in the integer part.
  final String groupChars = "' $groupingSep";
  final Set<String> usedGroupChars = <String>{};
  for (final int rune in integerPart.runes) {
    final String ch = String.fromCharCode(rune);
    if (groupChars.contains(ch)) {
      usedGroupChars.add(ch);
    }
  }
  String integerDigits;
  if (usedGroupChars.isEmpty) {
    if (!_digitsOnly.hasMatch(integerPart)) {
      return CsvAmountParseResult.error(
        'amountInvalid',
        currencyCode: cleaned.currencyCode,
      );
    }
    integerDigits = integerPart;
  } else {
    if (usedGroupChars.length > 1) {
      return CsvAmountParseResult.error(
        'amountInconsistentGrouping',
        currencyCode: cleaned.currencyCode,
      );
    }
    final String groupChar = usedGroupChars.single;
    final List<String> groups = integerPart.split(groupChar);
    if (groups.isEmpty ||
        groups.any((String group) => !_digitsOnly.hasMatch(group)) ||
        groups.first.isEmpty ||
        groups.first.length > 3 ||
        groups.skip(1).any((String group) => group.length != 3)) {
      return CsvAmountParseResult.error(
        'amountInconsistentGrouping',
        currencyCode: cleaned.currencyCode,
      );
    }
    integerDigits = groups.join();
  }

  final int? euros = int.tryParse(integerDigits);
  final int centsFraction = fractionPart.isEmpty
      ? 0
      : int.parse(fractionPart.padRight(2, '0'));
  if (euros == null) {
    return CsvAmountParseResult.error(
      'amountInvalid',
      currencyCode: cleaned.currencyCode,
    );
  }
  const int maxInt = 0x7fffffffffffffff;
  if (euros > (maxInt - centsFraction) ~/ 100) {
    return CsvAmountParseResult.error(
      'amountInvalid',
      currencyCode: cleaned.currencyCode,
    );
  }
  final int absolute = euros * 100 + centsFraction;
  final int signed = cleaned.negative && absolute != 0 ? -absolute : absolute;
  return CsvAmountParseResult.valid(signed, currencyCode: cleaned.currencyCode);
}

/// Parses an amount cell into signed integer cents.
///
/// When [format] is null the separator is inferred only when unambiguous;
/// isolated `1.234` returns `amountAmbiguous`.
CsvAmountParseResult parseCsvAmount(String input, {CsvNumberFormat? format}) {
  final _CleanedAmount cleaned = _cleanAmount(input);
  if (cleaned.errorCode != null) {
    return CsvAmountParseResult.error(
      cleaned.errorCode!,
      currencyCode: cleaned.currencyCode,
    );
  }
  if (format != null) {
    return _parseCleaned(cleaned, format);
  }

  final ({
    int dots,
    int commas,
    int digitsAfterLastDot,
    int digitsAfterLastComma,
  })
  stats = _separatorStats(cleaned.core);
  if (stats.dots > 0 && stats.commas > 0) {
    return _parseCleaned(
      cleaned,
      cleaned.core.lastIndexOf(',') > cleaned.core.lastIndexOf('.')
          ? CsvNumberFormat.decimalComma
          : CsvNumberFormat.decimalDot,
    );
  }
  if (stats.commas > 0) {
    if (stats.commas > 1) {
      return _parseCleaned(cleaned, CsvNumberFormat.decimalDot);
    }
    if (stats.digitsAfterLastComma == 1 || stats.digitsAfterLastComma == 2) {
      return _parseCleaned(cleaned, CsvNumberFormat.decimalComma);
    }
    if (stats.digitsAfterLastComma > 3) {
      return _parseCleaned(cleaned, CsvNumberFormat.decimalComma);
    }
    if (stats.digitsAfterLastComma == 3) {
      return CsvAmountParseResult.error(
        'amountAmbiguous',
        currencyCode: cleaned.currencyCode,
      );
    }
    return CsvAmountParseResult.error(
      'amountInvalid',
      currencyCode: cleaned.currencyCode,
    );
  }
  if (stats.dots > 0) {
    if (stats.dots > 1) {
      return _parseCleaned(cleaned, CsvNumberFormat.decimalComma);
    }
    if (stats.digitsAfterLastDot == 1 || stats.digitsAfterLastDot == 2) {
      return _parseCleaned(cleaned, CsvNumberFormat.decimalDot);
    }
    if (stats.digitsAfterLastDot > 3) {
      return _parseCleaned(cleaned, CsvNumberFormat.decimalDot);
    }
    if (stats.digitsAfterLastDot == 3) {
      return CsvAmountParseResult.error(
        'amountAmbiguous',
        currencyCode: cleaned.currencyCode,
      );
    }
    return CsvAmountParseResult.error(
      'amountInvalid',
      currencyCode: cleaned.currencyCode,
    );
  }
  return _parseCleaned(cleaned, CsvNumberFormat.decimalComma);
}

const Set<String> _knownCurrencyCodes = <String>{
  'EUR',
  'USD',
  'CHF',
  'GBP',
  'JPY',
  'CAD',
  'AUD',
  'NZD',
  'SEK',
  'NOK',
  'DKK',
  'PLN',
  'CZK',
  'HUF',
  'RON',
  'BGN',
  'TRY',
  'RUB',
  'INR',
  'CNY',
  'HKD',
  'SGD',
  'ZAR',
  'BRL',
  'MXN',
  'KRW',
  'ILS',
  'AED',
  'SAR',
  'THB',
  'MYR',
  'IDR',
  'PHP',
  'VND',
  'UAH',
};

final RegExp _headerCurrencyCodePattern = RegExp(r'\b([A-Z]{3})\b');

/// Extracts a EUR/non-EUR currency hint from an amount column header such as
/// `Betrag (USD)`, `Amount (EUR)` or `Betrag (€)`.
String? headerCurrencyCode(String header) {
  if (header.contains('€')) {
    return 'EUR';
  }
  if (header.contains(r'$')) {
    return 'USD';
  }
  if (header.contains('£')) {
    return 'GBP';
  }
  final String upper = header.toUpperCase();
  for (final RegExpMatch match in _headerCurrencyCodePattern.allMatches(
    upper,
  )) {
    final String code = match.group(1)!;
    if (_knownCurrencyCodes.contains(code)) {
      return code;
    }
  }
  return null;
}
