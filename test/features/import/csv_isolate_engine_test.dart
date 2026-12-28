import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/import/domain/csv_import_engine.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';
import 'package:saldovo/features/import/domain/csv_validation.dart';

void main() {
  test('isolate engine parses and validates files with progress', () async {
    const String csv =
        'Datum;Betrag;Text\n01.12.2026;-4,50;Kaffee\n02.12.2026;10,00;Gehalt\n';
    final Uint8List bytes = Uint8List.fromList(utf8.encode(csv));
    const IsolateCsvImportEngine engine = IsolateCsvImportEngine(
      forceIsolate: true,
    );
    final CsvParsedLayout layout = await engine.parseLayout(
      bytes,
      const CsvParseConfig(),
    );
    expect(layout.headerLineNumber, 1);
    expect(layout.columns.map((c) => c.label), <String>[
      'Datum',
      'Betrag',
      'Text',
    ]);
    final List<int> progress = <int>[];
    final CsvValidationResult result = await engine.validate(
      CsvValidationRequest(
        columns: layout.columns,
        dataRecords: layout.dataRecords,
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
        ),
        config: const CsvParseConfig(),
        accountId: 'acc',
        today: '2026-12-25',
        activeCategories: const <CsvCategoryOption>[],
        lastUsedCategoryIdsByKey: const <String, String?>{},
        activeImportSlots: const <String>{},
      ),
      onProgress: (int processed, int total) => progress.add(processed),
    );
    expect(result.summary.importable, 2);
    expect(progress, <int>[0, 2]);
  });

  test('isolate engine supports cancellation', () async {
    final StringBuffer buffer = StringBuffer('Datum;Betrag;Text\n');
    for (int i = 1; i <= 10000; i++) {
      final String day = (i % 28 + 1).toString().padLeft(2, '0');
      buffer.writeln('$day.11.2026;-$i,00;Text $i');
    }
    final Uint8List bytes = Uint8List.fromList(utf8.encode(buffer.toString()));
    const IsolateCsvImportEngine engine = IsolateCsvImportEngine(
      forceIsolate: true,
      isolateThresholdRows: 10,
    );
    final CsvParsedLayout layout = await engine.parseLayout(
      bytes,
      const CsvParseConfig(),
    );
    final CsvCancelToken token = CsvCancelToken();
    final Future<CsvValidationResult> future = engine.validate(
      CsvValidationRequest(
        columns: layout.columns,
        dataRecords: layout.dataRecords,
        mapping: const CsvImportMapping(
          dateColumn: 0,
          amountColumn: 1,
          title: DirectionalColumnMapping(single: 2),
        ),
        config: const CsvParseConfig(),
        accountId: 'acc',
        today: '2026-12-25',
        activeCategories: const <CsvCategoryOption>[],
        lastUsedCategoryIdsByKey: const <String, String?>{},
        activeImportSlots: const <String>{},
      ),
      cancelToken: token,
    );
    final Future<Object?> caught = future.then<Object?>(
      (_) => null,
      onError: (Object error) => error,
    );
    token.cancel();
    expect(await caught, isA<CsvTaskCancelled>());
  });
}
