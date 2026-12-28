import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/csv_models.dart';

/// Hand-off for a file picked on the history screen before opening the wizard.
class PendingImportFile extends Notifier<CsvPickedFile?> {
  @override
  CsvPickedFile? build() => null;

  void put(CsvPickedFile file) {
    state = file;
  }

  CsvPickedFile? take() {
    final CsvPickedFile? file = state;
    state = null;
    return file;
  }
}

final pendingImportFileProvider =
    NotifierProvider<PendingImportFile, CsvPickedFile?>(PendingImportFile.new);
