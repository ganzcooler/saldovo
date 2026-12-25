import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'file_picker_csv_file_picker.dart';
import '../domain/csv_file_picker.dart';

part 'csv_file_picker_provider.g.dart';

@Riverpod(keepAlive: true)
CsvFilePicker csvFilePicker(Ref ref) {
  return const FilePickerCsvFilePicker();
}
