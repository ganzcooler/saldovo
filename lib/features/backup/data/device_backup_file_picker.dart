import 'dart:typed_data';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/backup_file_picker.dart';
import '../domain/backup_format.dart';

/// Android SAF picker for one `.saldovo` backup file.
///
/// Only `content://` streams are accepted. The known size is checked before
/// reading and the streamed byte count is capped while reading.
class DeviceBackupFilePicker implements BackupFilePicker {
  const DeviceBackupFilePicker({
    this.limits = const BackupLimits(),
    this.pickFile,
    this.retrieveLostData,
  });

  final BackupLimits limits;

  /// Test seams around the platform picker.
  final Future<PlatformFile?> Function()? pickFile;
  final Future<LostFilePickerResult?> Function()? retrieveLostData;

  @override
  Future<PickedBackupFile?> pickBackupFile() async {
    try {
      final PlatformFile? file =
          await (pickFile?.call() ??
              FilePicker.pickFile(
                type: FileType.custom,
                allowedExtensions: <String>['saldovo'],
                androidOptions: const FilePickerAndroidOptions(
                  safOptions: AndroidSAFOptions(copyToCache: true),
                ),
              ));
      if (file == null) {
        return null;
      }
      return await _readPickedFile(file);
    } on CryptoFailure {
      rethrow;
    } on StorageFailure {
      rethrow;
    } on Exception {
      throw const StorageFailure(kind: StorageFailureKind.corrupt);
    }
  }

  @override
  Future<PickedBackupFile?> retrieveLostBackupFile() async {
    try {
      final LostFilePickerResult? lost;
      if (retrieveLostData != null) {
        lost = await retrieveLostData!();
      } else if (FilePickerPlatform.instance
          case final FilePickerAndroid android) {
        lost = await android.retrieveLostData();
      } else {
        return null;
      }
      if (lost == null) {
        return null;
      }
      if (lost.exception != null || lost.files.isEmpty) {
        if (lost.exception != null) {
          throw const StorageFailure(kind: StorageFailureKind.corrupt);
        }
        return null;
      }
      return await _readPickedFile(lost.files.first);
    } on CryptoFailure {
      rethrow;
    } on StorageFailure {
      rethrow;
    } on Exception {
      throw const StorageFailure(kind: StorageFailureKind.corrupt);
    }
  }

  Uri _sourceUri(PlatformFile file) {
    if (file is AndroidPlatformFile) {
      return file.safHandle?.uri ?? file.uri;
    }
    return file.uri;
  }

  Future<PickedBackupFile> _readPickedFile(PlatformFile file) async {
    if (_sourceUri(file).scheme != 'content') {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    final int? knownSize = file.lengthSync() ?? await file.length();
    if (knownSize != null && knownSize > limits.maxBackupFileBytes) {
      throw const CryptoFailure(kind: CryptoFailureKind.fileTooLarge);
    }
    final BytesBuilder builder = BytesBuilder(copy: false);
    int total = 0;
    await for (final Uint8List chunk in file.readAsByteStream()) {
      total += chunk.length;
      if (total > limits.maxBackupFileBytes) {
        throw const CryptoFailure(kind: CryptoFailureKind.fileTooLarge);
      }
      builder.add(chunk);
    }
    return PickedBackupFile(fileName: file.name, bytes: builder.takeBytes());
  }
}
