import 'dart:io';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/csv_import_engine.dart';

part 'csv_import_engine_provider.g.dart';

@Riverpod(keepAlive: true)
CsvImportEngine csvImportEngine(Ref ref) {
  final bool isTest = Platform.environment['FLUTTER_TEST'] == 'true';
  return isTest
      ? const IsolateCsvImportEngine()
      : const IsolateCsvImportEngine(
          isolateThresholdRows: 0,
          isolateThresholdBytes: 0,
        );
}
