import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/backup_file_actions.dart';
import '../domain/backup_format.dart';

/// Abstraction over the SAF save picker for testability.
abstract interface class BackupFileSaver {
  Future<Uri?> save({
    required String path,
    required String fileName,
    required Uint8List bytes,
    required String title,
  });
}

class FilePickerBackupFileSaver implements BackupFileSaver {
  const FilePickerBackupFileSaver();

  @override
  Future<Uri?> save({
    required String path,
    required String fileName,
    required Uint8List bytes,
    required String title,
  }) async {
    if (FilePicker.supportsSaveFileFromStream) {
      final File file = File(path);
      final Stream<Uint8List> stream = file.openRead().map(
        (List<int> chunk) =>
            chunk is Uint8List ? chunk : Uint8List.fromList(chunk),
      );
      return FilePicker.saveFileFromStream(
        fileName: fileName,
        data: stream,
        mimeType: BackupFormat.mimeType,
        dialogTitle: title,
      );
    }
    return FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: BackupFormat.mimeType,
      dialogTitle: title,
    );
  }
}

/// Android Share-Sheet (content:// FileProvider with read grant) and SAF save.
typedef ShareFileInvoker = Future<ShareResult> Function(ShareParams params);

class PlatformBackupFileActions implements BackupFileActions {
  PlatformBackupFileActions({
    ShareFileInvoker? shareInvoker,
    this.saver = const FilePickerBackupFileSaver(),
  }) : _shareInvoker = shareInvoker ?? SharePlus.instance.share;

  final ShareFileInvoker _shareInvoker;
  final BackupFileSaver saver;

  @override
  Future<BackupFileOutcome> share({
    required String path,
    required String fileName,
    required String title,
  }) async {
    final ShareResult result = await _shareInvoker(
      ShareParams(
        files: <XFile>[
          XFile(path, mimeType: BackupFormat.mimeType, name: fileName),
        ],
        title: title,
        subject: title,
      ),
    );
    return switch (result.status) {
      ShareResultStatus.success => BackupFileOutcome.success,
      ShareResultStatus.dismissed => BackupFileOutcome.cancelled,
      ShareResultStatus.unavailable => BackupFileOutcome.unavailable,
    };
  }

  @override
  Future<BackupFileOutcome> saveToFile({
    required String path,
    required String fileName,
    required Uint8List bytes,
    required String title,
  }) async {
    final Uri? uri = await saver.save(
      path: path,
      fileName: fileName,
      bytes: bytes,
      title: title,
    );
    return uri == null
        ? BackupFileOutcome.cancelled
        : BackupFileOutcome.success;
  }
}
