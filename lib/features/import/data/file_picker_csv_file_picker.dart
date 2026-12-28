import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../domain/csv_file_picker.dart';
import '../domain/csv_layout.dart';
import '../domain/csv_models.dart';

/// Android SAF file picker for exactly one CSV file. Reads bytes in memory;
/// no temporary working copy is written to disk.
class FilePickerCsvFilePicker implements CsvFilePicker {
  const FilePickerCsvFilePicker();

  @override
  Future<CsvPickedFile?> pickCsvFile() async {
    final PlatformFile? file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: <String>['csv', 'txt'],
    );
    if (file == null) {
      return null;
    }
    final int? knownSize = file.lengthSync() ?? await file.length();
    if (knownSize != null && knownSize > csvMaxFileSizeBytes) {
      return CsvPickedFile(
        fileName: file.name,
        bytes: Uint8List(0),
        sizeOverride: knownSize,
      );
    }
    final Uint8List bytes = await file.readAsBytes();
    return CsvPickedFile(
      fileName: file.name,
      bytes: bytes,
      sizeOverride: knownSize,
    );
  }
}
