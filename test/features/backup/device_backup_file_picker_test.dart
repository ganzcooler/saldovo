import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/backup/data/device_backup_file_picker.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';
import 'package:saldovo/features/backup/domain/backup_restore_models.dart';

base class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile({
    this.name = 'saldovo-backup.saldovo',
    Uri? uri,
    this.knownSize,
    this.lengthValue,
    this.chunks = const <Uint8List>[],
  }) : uri = uri ?? Uri.parse('content://com.android.providers/document/1');

  @override
  final String name;

  @override
  final Uri uri;

  final int? knownSize;
  final int? lengthValue;
  final List<Uint8List> chunks;
  int chunksRead = 0;

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => knownSize;

  @override
  Future<int?> length() async => lengthValue;

  @override
  Future<Uint8List> readAsBytes() async {
    throw UnimplementedError();
  }

  @override
  Stream<Uint8List> readAsByteStream() async* {
    for (final Uint8List chunk in chunks) {
      chunksRead++;
      yield chunk;
      await Future<void>.delayed(Duration.zero);
    }
  }
}

void main() {
  test('content URI files stream bytes and report their name', () async {
    final _FakePlatformFile file = _FakePlatformFile(
      knownSize: 4,
      chunks: <Uint8List>[
        Uint8List.fromList(<int>[1, 2]),
        Uint8List.fromList(<int>[3, 4]),
      ],
    );
    final DeviceBackupFilePicker picker = DeviceBackupFilePicker(
      pickFile: () async => file,
    );
    final PickedBackupFile? picked = await picker.pickBackupFile();
    expect(picked, isNotNull);
    expect(picked!.fileName, 'saldovo-backup.saldovo');
    expect(picked.bytes, <int>[1, 2, 3, 4]);
    expect(file.chunksRead, 2);
  });

  test(
    'known size over 64 MiB is rejected before reading the stream',
    () async {
      final _FakePlatformFile file = _FakePlatformFile(
        knownSize: BackupFormat.maxBackupFileBytes + 1,
        chunks: <Uint8List>[
          Uint8List.fromList(<int>[1]),
        ],
      );
      final DeviceBackupFilePicker picker = DeviceBackupFilePicker(
        pickFile: () async => file,
      );
      await expectLater(
        picker.pickBackupFile(),
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.fileTooLarge,
          ),
        ),
      );
      expect(file.chunksRead, 0);
    },
  );

  test('streaming enforces the size limit while reading', () async {
    final _FakePlatformFile file = _FakePlatformFile(
      chunks: <Uint8List>[
        Uint8List.fromList(List<int>.filled(6, 1)),
        Uint8List.fromList(List<int>.filled(6, 2)),
      ],
    );
    final DeviceBackupFilePicker picker = DeviceBackupFilePicker(
      limits: const BackupLimits(maxBackupFileBytes: 10),
      pickFile: () async => file,
    );
    await expectLater(
      picker.pickBackupFile(),
      throwsA(
        isA<CryptoFailure>().having(
          (CryptoFailure e) => e.kind,
          'kind',
          CryptoFailureKind.fileTooLarge,
        ),
      ),
    );
    expect(file.chunksRead, 2);
  });

  test('non-content URIs are rejected without reading', () async {
    final _FakePlatformFile file = _FakePlatformFile(
      uri: Uri.file('/tmp/saldovo-backup.saldovo'),
      knownSize: 1,
      chunks: <Uint8List>[
        Uint8List.fromList(<int>[1]),
      ],
    );
    final DeviceBackupFilePicker picker = DeviceBackupFilePicker(
      pickFile: () async => file,
    );
    await expectLater(picker.pickBackupFile(), throwsA(isA<CryptoFailure>()));
    expect(file.chunksRead, 0);
  });

  test('picker cancel is neutral and lost data is recovered', () async {
    final DeviceBackupFilePicker cancelled = DeviceBackupFilePicker(
      pickFile: () async => null,
    );
    expect(await cancelled.pickBackupFile(), isNull);

    final _FakePlatformFile file = _FakePlatformFile(
      knownSize: 2,
      chunks: <Uint8List>[
        Uint8List.fromList(<int>[9, 8]),
      ],
    );
    final DeviceBackupFilePicker recovered = DeviceBackupFilePicker(
      retrieveLostData: () async =>
          LostFilePickerResult(files: <PlatformFile>[file]),
    );
    final PickedBackupFile? picked = await recovered.retrieveLostBackupFile();
    expect(picked!.bytes, <int>[9, 8]);

    final DeviceBackupFilePicker none = DeviceBackupFilePicker(
      retrieveLostData: () async => null,
    );
    expect(await none.retrieveLostBackupFile(), isNull);
  });

  test('unknown size falls back to async length check', () async {
    final _FakePlatformFile file = _FakePlatformFile(
      name: 'other.saldovo',
      knownSize: null,
      lengthValue: BackupFormat.maxBackupFileBytes + 1,
      chunks: <Uint8List>[
        Uint8List.fromList(<int>[1]),
      ],
    );
    final DeviceBackupFilePicker picker = DeviceBackupFilePicker(
      pickFile: () async => file,
    );
    await expectLater(picker.pickBackupFile(), throwsA(isA<CryptoFailure>()));
    expect(file.chunksRead, 0);
  });

  test('Android cache copy with SAF content handle is accepted', () async {
    final Directory temp = Directory.systemTemp.createTempSync(
      'saldovo-picker-saf-',
    );
    addTearDown(() {
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });
    final File cacheFile = File('${temp.path}/cached.saldovo')
      ..writeAsBytesSync(<int>[1, 2, 3]);
    final AndroidPlatformFile file = AndroidPlatformFile(
      name: 'saldovo-backup.saldovo',
      uri: Uri.file(cacheFile.path),
      safHandle: AndroidSAFHandle(
        uri: Uri.parse('content://com.android.providers/document/9'),
        accessMode: AndroidSAFAccessMode.readOnly,
      ),
      bytesLength: 3,
    );
    final DeviceBackupFilePicker picker = DeviceBackupFilePicker(
      pickFile: () async => file,
    );
    final PickedBackupFile? picked = await picker.pickBackupFile();
    expect(picked, isNotNull);
    expect(picked!.bytes, <int>[1, 2, 3]);
  });
}
