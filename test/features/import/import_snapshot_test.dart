import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/import/domain/import_snapshot.dart';

void main() {
  test('parse tolerates non-string format values', () {
    final String raw = jsonEncode(<String, Object?>{
      'formatVersion': 1,
      'encoding': 'utf8',
      'delimiter': 'comma',
      'headerless': false,
      'headerline': 1,
      'dateFormat': 42,
      'numberFormat': <String>['decimalComma'],
      'columns': <String>['Datum', 'Betrag'],
      'mapping': <String, Object?>{'date': 0, 'fallbackCategoryId': 7},
    });

    final ImportSnapshotView view = ImportSnapshotView.parse(raw);

    expect(view.dateFormat, isNull);
    expect(view.numberFormat, isNull);
    expect(view.columns, <String>['Datum', 'Betrag']);
    expect(view.mapping['fallbackCategoryId'], 7);
  });
}
