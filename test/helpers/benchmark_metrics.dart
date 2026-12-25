import 'dart:io';

/// Records a benchmark metric for the reproducible host benchmark procedure.
///
/// Prints to stdout so `flutter test --reporter expanded` shows it, and
/// appends to `SALDO_BENCHMARK_OUT` when `tool/benchmark.sh` runs so
/// `docs/measurements.md` can be updated from real measurements.
void recordMetric(String name, Object value) {
  final String line = 'BENCH $name=$value';
  stdout.writeln(line);
  final String? output = Platform.environment['SALDO_BENCHMARK_OUT'];
  if (output != null && output.isNotEmpty) {
    final File file = File(output);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
  }
}

/// Returns the p-th percentile (p in 0..100, nearest-rank) of [values].
num percentile(List<num> values, double p) {
  if (values.isEmpty) {
    return 0;
  }
  final List<num> sorted = List<num>.of(values)..sort();
  final int index = ((p / 100) * sorted.length).ceil() - 1;
  final int clamped = index < 0
      ? 0
      : (index >= sorted.length ? sorted.length - 1 : index);
  return sorted[clamped];
}

num median(List<num> values) => percentile(values, 50);
