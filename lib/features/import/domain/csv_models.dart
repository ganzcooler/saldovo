import 'dart:typed_data';

import 'csv_amount_parser.dart';
import 'csv_date_parser.dart';
import 'csv_encoding.dart';
import 'csv_parser.dart';

enum CsvImportValueSource { bookingDate, valueDate, amount, debit, credit }

class CsvBlockingIssue {
  const CsvBlockingIssue(this.code, this.message);

  final String code;
  final String message;
}

class CsvColumn {
  const CsvColumn({
    required this.index,
    required this.label,
    required this.rawName,
    this.sample,
  });

  final int index;
  final String label;
  final String rawName;
  final String? sample;
}

class DirectionalColumnMapping {
  const DirectionalColumnMapping({this.single, this.income, this.expense});

  /// Fallback single column for one mode or unknown/empty direction.
  final int? single;
  final int? income;
  final int? expense;

  bool get isEmpty => single == null && income == null && expense == null;

  bool get hasDirectionalSources => income != null || expense != null;

  int? columnFor({required bool? incomeDirection}) {
    if (incomeDirection != null) {
      final int? directional = incomeDirection ? income : expense;
      if (directional != null) {
        return directional;
      }
    }
    return single;
  }

  static const Object _unset = Object();

  DirectionalColumnMapping copyWith({
    Object? single = _unset,
    Object? income = _unset,
    Object? expense = _unset,
  }) {
    return DirectionalColumnMapping(
      single: identical(single, _unset) ? this.single : single as int?,
      income: identical(income, _unset) ? this.income : income as int?,
      expense: identical(expense, _unset) ? this.expense : expense as int?,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DirectionalColumnMapping &&
        other.single == single &&
        other.income == income &&
        other.expense == expense;
  }

  @override
  int get hashCode => Object.hash(single, income, expense);
}

class CsvParseConfig {
  const CsvParseConfig({
    this.encodingOverride,
    this.delimiterOverride,
    this.headerless = false,
    this.headerLineOverride,
    this.dateFormatOverride,
    this.numberFormatOverride,
  });

  final CsvEncoding? encodingOverride;
  final CsvDelimiter? delimiterOverride;
  final bool headerless;
  final int? headerLineOverride;
  final CsvDateFormat? dateFormatOverride;
  final CsvNumberFormat? numberFormatOverride;

  static const Object _unset = Object();

  CsvParseConfig copyWith({
    Object? encodingOverride = _unset,
    Object? delimiterOverride = _unset,
    bool? headerless,
    Object? headerLineOverride = _unset,
    Object? dateFormatOverride = _unset,
    Object? numberFormatOverride = _unset,
  }) {
    return CsvParseConfig(
      encodingOverride: identical(encodingOverride, _unset)
          ? this.encodingOverride
          : encodingOverride as CsvEncoding?,
      delimiterOverride: identical(delimiterOverride, _unset)
          ? this.delimiterOverride
          : delimiterOverride as CsvDelimiter?,
      headerless: headerless ?? this.headerless,
      headerLineOverride: identical(headerLineOverride, _unset)
          ? this.headerLineOverride
          : headerLineOverride as int?,
      dateFormatOverride: identical(dateFormatOverride, _unset)
          ? this.dateFormatOverride
          : dateFormatOverride as CsvDateFormat?,
      numberFormatOverride: identical(numberFormatOverride, _unset)
          ? this.numberFormatOverride
          : numberFormatOverride as CsvNumberFormat?,
    );
  }
}

class CsvImportMapping {
  const CsvImportMapping({
    this.dateColumn,
    this.valueDateColumn,
    this.amountColumn,
    this.debitColumn,
    this.creditColumn,
    this.additionalAmountColumn,
    this.title = const DirectionalColumnMapping(),
    this.payee = const DirectionalColumnMapping(),
    this.noteColumn,
    this.categoryColumn,
    this.currencyColumn,
    this.statusColumn,
    this.directionColumn,
    this.ownIbanColumn,
    this.counterIbanColumn,
    this.invertSign = false,
    this.fallbackCategoryId,
  });

  final int? dateColumn;
  final int? valueDateColumn;
  final int? amountColumn;
  final int? debitColumn;
  final int? creditColumn;
  final int? additionalAmountColumn;
  final DirectionalColumnMapping title;
  final DirectionalColumnMapping payee;
  final int? noteColumn;
  final int? categoryColumn;
  final int? currencyColumn;
  final int? statusColumn;
  final int? directionColumn;
  final int? ownIbanColumn;
  final int? counterIbanColumn;
  final bool invertSign;
  final String? fallbackCategoryId;

  bool get hasTitleSource =>
      !title.isEmpty || !payee.isEmpty || noteColumn != null;

  bool get usesSplitAmount =>
      amountColumn == null && (debitColumn != null || creditColumn != null);

  static const Object _unset = Object();

  CsvImportMapping copyWith({
    Object? dateColumn = _unset,
    Object? valueDateColumn = _unset,
    Object? amountColumn = _unset,
    Object? debitColumn = _unset,
    Object? creditColumn = _unset,
    Object? additionalAmountColumn = _unset,
    DirectionalColumnMapping? title,
    DirectionalColumnMapping? payee,
    Object? noteColumn = _unset,
    Object? categoryColumn = _unset,
    Object? currencyColumn = _unset,
    Object? statusColumn = _unset,
    Object? directionColumn = _unset,
    Object? ownIbanColumn = _unset,
    Object? counterIbanColumn = _unset,
    bool? invertSign,
    Object? fallbackCategoryId = _unset,
  }) {
    return CsvImportMapping(
      dateColumn: identical(dateColumn, _unset)
          ? this.dateColumn
          : dateColumn as int?,
      valueDateColumn: identical(valueDateColumn, _unset)
          ? this.valueDateColumn
          : valueDateColumn as int?,
      amountColumn: identical(amountColumn, _unset)
          ? this.amountColumn
          : amountColumn as int?,
      debitColumn: identical(debitColumn, _unset)
          ? this.debitColumn
          : debitColumn as int?,
      creditColumn: identical(creditColumn, _unset)
          ? this.creditColumn
          : creditColumn as int?,
      additionalAmountColumn: identical(additionalAmountColumn, _unset)
          ? this.additionalAmountColumn
          : additionalAmountColumn as int?,
      title: title ?? this.title,
      payee: payee ?? this.payee,
      noteColumn: identical(noteColumn, _unset)
          ? this.noteColumn
          : noteColumn as int?,
      categoryColumn: identical(categoryColumn, _unset)
          ? this.categoryColumn
          : categoryColumn as int?,
      currencyColumn: identical(currencyColumn, _unset)
          ? this.currencyColumn
          : currencyColumn as int?,
      statusColumn: identical(statusColumn, _unset)
          ? this.statusColumn
          : statusColumn as int?,
      directionColumn: identical(directionColumn, _unset)
          ? this.directionColumn
          : directionColumn as int?,
      ownIbanColumn: identical(ownIbanColumn, _unset)
          ? this.ownIbanColumn
          : ownIbanColumn as int?,
      counterIbanColumn: identical(counterIbanColumn, _unset)
          ? this.counterIbanColumn
          : counterIbanColumn as int?,
      invertSign: invertSign ?? this.invertSign,
      fallbackCategoryId: identical(fallbackCategoryId, _unset)
          ? this.fallbackCategoryId
          : fallbackCategoryId as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CsvImportMapping &&
        other.dateColumn == dateColumn &&
        other.valueDateColumn == valueDateColumn &&
        other.amountColumn == amountColumn &&
        other.debitColumn == debitColumn &&
        other.creditColumn == creditColumn &&
        other.additionalAmountColumn == additionalAmountColumn &&
        other.title == title &&
        other.payee == payee &&
        other.noteColumn == noteColumn &&
        other.categoryColumn == categoryColumn &&
        other.currencyColumn == currencyColumn &&
        other.statusColumn == statusColumn &&
        other.directionColumn == directionColumn &&
        other.ownIbanColumn == ownIbanColumn &&
        other.counterIbanColumn == counterIbanColumn &&
        other.invertSign == invertSign &&
        other.fallbackCategoryId == fallbackCategoryId;
  }

  @override
  int get hashCode => Object.hash(
    dateColumn,
    valueDateColumn,
    amountColumn,
    debitColumn,
    creditColumn,
    additionalAmountColumn,
    title,
    payee,
    noteColumn,
    categoryColumn,
    currencyColumn,
    statusColumn,
    directionColumn,
    ownIbanColumn,
    counterIbanColumn,
    invertSign,
    fallbackCategoryId,
  );
}

class CsvParsedLayout {
  const CsvParsedLayout({
    required this.encoding,
    required this.encodingRequiresChoice,
    required this.delimiter,
    required this.records,
    required this.headerRecordIndex,
    required this.headerLineNumber,
    required this.headerConfident,
    required this.columns,
    required this.dataRecords,
    required this.blockingIssues,
  });

  final CsvEncoding encoding;
  final bool encodingRequiresChoice;
  final CsvDelimiter delimiter;
  final List<CsvRecord> records;
  final int? headerRecordIndex;
  final int headerLineNumber;
  final bool headerConfident;
  final List<CsvColumn> columns;
  final List<CsvRecord> dataRecords;
  final List<CsvBlockingIssue> blockingIssues;

  bool get hasHeader => headerRecordIndex != null;

  int get totalDataRows => dataRecords.length;

  bool get isBlocked => blockingIssues.isNotEmpty;
}

class CsvPickedFile {
  const CsvPickedFile({
    required this.fileName,
    required this.bytes,
    this.sizeOverride,
  });

  final String fileName;
  final Uint8List bytes;

  /// Known file size from SAF metadata, used to block >20 MB before reading.
  final int? sizeOverride;

  int get size => sizeOverride ?? bytes.length;
}
