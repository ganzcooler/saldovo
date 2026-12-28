/// Date formats supported by the generic CSV importer.
enum CsvDateFormat {
  ddMMyyyy,
  ddMMyy,
  dMyyyy,
  yyyyMMdd,
  yyyyMMddHHmmss,
  slashDmy,
  slashMdy,
}

extension CsvDateFormatLabel on CsvDateFormat {
  String get pattern => switch (this) {
    CsvDateFormat.ddMMyyyy => 'TT.MM.JJJJ',
    CsvDateFormat.ddMMyy => 'TT.MM.JJ',
    CsvDateFormat.dMyyyy => 'T.M.JJJJ',
    CsvDateFormat.yyyyMMdd => 'JJJJ-MM-TT',
    CsvDateFormat.yyyyMMddHHmmss => 'JJJJ-MM-TT HH:MM:SS',
    CsvDateFormat.slashDmy => 'TT/MM/JJJJ',
    CsvDateFormat.slashMdy => 'MM/TT/JJJJ',
  };
}

class CsvDateFormatDetection {
  const CsvDateFormatDetection({
    this.format,
    this.ambiguous = false,
    this.errorCode,
  });

  final CsvDateFormat? format;
  final bool ambiguous;
  final String? errorCode;
}

class CsvDateParseResult {
  const CsvDateParseResult.valid(this.isoDate, this.date) : errorCode = null;

  const CsvDateParseResult.error(this.errorCode) : isoDate = null, date = null;

  final String? isoDate;
  final DateTime? date;
  final String? errorCode;

  bool get isValid => isoDate != null;
}

final RegExp _isoWithOptionalTime = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}):(\d{2}):(\d{2}))?$',
);
final RegExp _dotPattern = RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{2}|\d{4})$');
final RegExp _slashPattern = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{2}|\d{4})$');

String _formatIso(int year, int month, int day) {
  return '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

int? _yearFromToken(String token) {
  final int? parsed = int.tryParse(token);
  if (parsed == null) {
    return null;
  }
  if (token.length == 2) {
    return 2000 + parsed;
  }
  if (parsed < 1000) {
    return null;
  }
  return parsed;
}

CsvDateParseResult _buildDate(
  int year,
  int month,
  int day, {
  required String invalidCode,
}) {
  if (month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31 ||
      year < 1000 ||
      year > 9999) {
    return CsvDateParseResult.error(invalidCode);
  }
  final DateTime date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return CsvDateParseResult.error(invalidCode);
  }
  return CsvDateParseResult.valid(_formatIso(year, month, day), date);
}

CsvDateParseResult _parseIso(String value) {
  final RegExpMatch? match = _isoWithOptionalTime.firstMatch(value);
  if (match == null) {
    return const CsvDateParseResult.error('dateInvalid');
  }
  final int year = int.parse(match.group(1)!);
  final int month = int.parse(match.group(2)!);
  final int day = int.parse(match.group(3)!);
  final String? hour = match.group(4);
  if (hour != null) {
    final int h = int.parse(hour);
    final int m = int.parse(match.group(5)!);
    final int s = int.parse(match.group(6)!);
    if (h > 23 || m > 59 || s > 59) {
      return const CsvDateParseResult.error('dateInvalid');
    }
  }
  return _buildDate(year, month, day, invalidCode: 'dateInvalid');
}

CsvDateParseResult _parseDot(String value) {
  final RegExpMatch? match = _dotPattern.firstMatch(value);
  if (match == null) {
    return const CsvDateParseResult.error('dateInvalid');
  }
  final int? year = _yearFromToken(match.group(3)!);
  if (year == null) {
    return const CsvDateParseResult.error('dateInvalid');
  }
  return _buildDate(
    year,
    int.parse(match.group(2)!),
    int.parse(match.group(1)!),
    invalidCode: 'dateInvalid',
  );
}

CsvDateParseResult _parseSlash(String value, {required bool dayFirst}) {
  final RegExpMatch? match = _slashPattern.firstMatch(value);
  if (match == null) {
    return const CsvDateParseResult.error('dateInvalid');
  }
  final int first = int.parse(match.group(1)!);
  final int second = int.parse(match.group(2)!);
  final int? year = _yearFromToken(match.group(3)!);
  if (year == null) {
    return const CsvDateParseResult.error('dateInvalid');
  }
  return _buildDate(
    year,
    dayFirst ? second : first,
    dayFirst ? first : second,
    invalidCode: 'dateInvalid',
  );
}

CsvDateParseResult _parseWithFormat(String value, CsvDateFormat format) {
  switch (format) {
    case CsvDateFormat.yyyyMMdd:
    case CsvDateFormat.yyyyMMddHHmmss:
      return _parseIso(value);
    case CsvDateFormat.ddMMyyyy:
    case CsvDateFormat.ddMMyy:
    case CsvDateFormat.dMyyyy:
      return _parseDot(value);
    case CsvDateFormat.slashDmy:
      return _parseSlash(value, dayFirst: true);
    case CsvDateFormat.slashMdy:
      return _parseSlash(value, dayFirst: false);
  }
}

/// Parses a local date cell. Time components of timestamp values are ignored.
CsvDateParseResult parseCsvDate(String input, {CsvDateFormat? format}) {
  final String value = input.trim();
  if (value.isEmpty) {
    return const CsvDateParseResult.error('dateEmpty');
  }
  if (format != null) {
    return _parseWithFormat(value, format);
  }
  if (_isoWithOptionalTime.hasMatch(value)) {
    return _parseIso(value);
  }
  if (_dotPattern.hasMatch(value)) {
    return _parseDot(value);
  }
  final RegExpMatch? slash = _slashPattern.firstMatch(value);
  if (slash != null) {
    final int first = int.parse(slash.group(1)!);
    final int second = int.parse(slash.group(2)!);
    if (first > 12 && second <= 12) {
      return _parseSlash(value, dayFirst: true);
    }
    if (second > 12 && first <= 12) {
      return _parseSlash(value, dayFirst: false);
    }
    return const CsvDateParseResult.error('dateFormatAmbiguous');
  }
  return const CsvDateParseResult.error('dateInvalid');
}

/// Resolves the date format for a column, requiring an explicit choice for
/// ambiguous slash dates.
CsvDateFormatDetection detectCsvDateFormat(
  Iterable<String> rawValues, {
  CsvDateFormat? override,
}) {
  if (override != null) {
    return CsvDateFormatDetection(format: override);
  }
  final List<String> values = rawValues
      .map((String value) => value.trim())
      .where((String value) => value.isNotEmpty)
      .toList(growable: false);
  if (values.isEmpty) {
    return const CsvDateFormatDetection();
  }

  final List<String> slashValues = values
      .where((String value) => _slashPattern.hasMatch(value))
      .toList(growable: false);
  if (slashValues.isNotEmpty) {
    bool canDayFirst = true;
    bool canMonthFirst = true;
    for (final String value in slashValues) {
      final RegExpMatch match = _slashPattern.firstMatch(value)!;
      final int first = int.parse(match.group(1)!);
      final int second = int.parse(match.group(2)!);
      final int? year = _yearFromToken(match.group(3)!);
      if (year == null) {
        canDayFirst = false;
        canMonthFirst = false;
        break;
      }
      final CsvDateParseResult dayFirst = _buildDate(
        year,
        second,
        first,
        invalidCode: 'dateInvalid',
      );
      final CsvDateParseResult monthFirst = _buildDate(
        year,
        first,
        second,
        invalidCode: 'dateInvalid',
      );
      if (!dayFirst.isValid) {
        canDayFirst = false;
      }
      if (!monthFirst.isValid) {
        canMonthFirst = false;
      }
    }
    if (canDayFirst && canMonthFirst) {
      return const CsvDateFormatDetection(
        ambiguous: true,
        errorCode: 'dateFormatAmbiguous',
      );
    }
    if (canDayFirst) {
      return const CsvDateFormatDetection(format: CsvDateFormat.slashDmy);
    }
    if (canMonthFirst) {
      return const CsvDateFormatDetection(format: CsvDateFormat.slashMdy);
    }
    return const CsvDateFormatDetection(
      ambiguous: true,
      errorCode: 'dateFormatAmbiguous',
    );
  }

  final List<String> isoValues = values
      .where((String value) => _isoWithOptionalTime.hasMatch(value))
      .toList(growable: false);
  if (isoValues.isNotEmpty) {
    final bool hasTime = isoValues.any((String value) => value.contains(':'));
    return CsvDateFormatDetection(
      format: hasTime ? CsvDateFormat.yyyyMMddHHmmss : CsvDateFormat.yyyyMMdd,
    );
  }

  final List<String> dotValues = values
      .where((String value) => _dotPattern.hasMatch(value))
      .toList(growable: false);
  if (dotValues.isNotEmpty) {
    bool hasTwoDigitYear = false;
    bool hasSingleDigitParts = false;
    for (final String value in dotValues) {
      final RegExpMatch match = _dotPattern.firstMatch(value)!;
      if (match.group(3)!.length == 2) {
        hasTwoDigitYear = true;
      }
      if (match.group(1)!.length == 1 || match.group(2)!.length == 1) {
        hasSingleDigitParts = true;
      }
    }
    if (hasTwoDigitYear) {
      return const CsvDateFormatDetection(format: CsvDateFormat.ddMMyy);
    }
    if (hasSingleDigitParts) {
      return const CsvDateFormatDetection(format: CsvDateFormat.dMyyyy);
    }
    return const CsvDateFormatDetection(format: CsvDateFormat.ddMMyyyy);
  }
  return const CsvDateFormatDetection();
}
