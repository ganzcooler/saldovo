import 'dart:io';

/// Returns available bytes on the volume containing [directory], or null when
/// the filesystem query is unavailable. Conservative callers treat null as
/// allowed and rely on IO/SQLite error handling as the final safety net.
Future<int?> readAvailableBytes(Directory directory) async {
  try {
    final ProcessResult result = await Process.run('df', <String>[
      '-k',
      directory.path,
    ]);
    if (result.exitCode != 0) {
      return null;
    }
    final List<String> lines = result.stdout
        .toString()
        .trim()
        .split('\n')
        .where((String line) => line.trim().isNotEmpty)
        .toList(growable: false);
    if (lines.length < 2) {
      return null;
    }
    final List<String> fields = lines.last.trim().split(RegExp(r'\s+'));
    if (fields.length < 4) {
      return null;
    }
    final int? availableKb = int.tryParse(fields[3]);
    if (availableKb == null) {
      return null;
    }
    return availableKb * 1024;
  } on ProcessException {
    return null;
  }
}
