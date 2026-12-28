import 'package:saldovo/features/import/domain/csv_file_picker.dart';
import 'package:saldovo/features/import/domain/csv_models.dart';

class FakeCsvFilePicker implements CsvFilePicker {
  CsvPickedFile? nextFile;
  Object? error;
  int calls = 0;

  @override
  Future<CsvPickedFile?> pickCsvFile() async {
    calls++;
    if (error != null) {
      throw error!;
    }
    return nextFile;
  }
}
