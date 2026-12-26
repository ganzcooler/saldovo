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
    files = <File>[..._dartFiles('lib/features'), File('lib/app/app.dart')]
        .where(
          (File file) =>
              file.path.contains(
                '${Platform.pathSeparator}presentation${Platform.pathSeparator}',
              ) ||
              file.path == 'lib/app/app.dart',
        )
        .toList();
    expect(files, isNotEmpty);
    for (final File file in files) {
      final String contents = file.readAsStringSync();
      expect(contents, isNot(contains('package:drift')), reason: file.path);
      expect(contents, isNot(contains('app_database.dart')), reason: file.path);
    }
  });

  test('core infrastructure does not depend on feature slices', () {
    final List<File> files = <File>[
      ..._dartFiles('lib/core/database'),
      ..._dartFiles('lib/core/theme'),
      ..._dartFiles('lib/core/diagnostics'),
      ..._dartFiles('lib/core/domain'),
    ];
    expect(files, isNotEmpty);
    for (final File file in files) {
      final List<String> imports = file
          .readAsLinesSync()
          .where((String line) => line.startsWith('import '))
          .toList();
      for (final String line in imports) {
        expect(line, isNot(contains('features/')), reason: file.path);
      }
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
