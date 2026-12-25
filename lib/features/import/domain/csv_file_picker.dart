import 'csv_models.dart';

abstract interface class CsvFilePicker {
  /// Opens Android SAF for exactly one CSV file. Returns null when canceled.
  Future<CsvPickedFile?> pickCsvFile();
}
