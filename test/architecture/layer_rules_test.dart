import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<File> _dartFiles(String directory) {
  final Directory dir = Directory(directory);
  if (!dir.existsSync()) {
    return const <File>[];
  }
  return dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((File file) => file.path.endsWith('.dart'))
      .toList();
}

void main() {
  test('presentation never imports drift or database rows', () {
    final List<File>
    files = <File>[..._dartFiles('lib/features'), ..._dartFiles('lib/app')]
        .where(
          (File file) =>
              file.path.contains(
                '${Platform.pathSeparator}presentation${Platform.pathSeparator}',
              ) ||
              file.path.startsWith('lib/app/'),
        )
        .toList();
    expect(files, isNotEmpty);
    for (final File file in files) {
      final String contents = file.readAsStringSync();
      expect(contents, isNot(contains('package:drift')), reason: file.path);
      expect(contents, isNot(contains('app_database.dart')), reason: file.path);
    }
  });

  test('domain is independent of persistence and Flutter UI', () {
    final List<File> files = _dartFiles('lib/features')
        .where(
          (File file) =>
              file.path.contains(
                '${Platform.pathSeparator}domain${Platform.pathSeparator}',
              ) &&
              !file.path.endsWith('.g.dart') &&
              !file.path.endsWith('.freezed.dart'),
        )
        .toList();
    expect(files, isNotEmpty);
    for (final File file in files) {
      final String contents = file.readAsStringSync();
      expect(contents, isNot(contains('package:drift')), reason: file.path);
      expect(contents, isNot(contains('app_database.dart')), reason: file.path);
      expect(contents, isNot(contains('package:flutter/')), reason: file.path);
      expect(
        contents,
        isNot(contains('package:material_ui')),
        reason: file.path,
      );
    }
  });
}
