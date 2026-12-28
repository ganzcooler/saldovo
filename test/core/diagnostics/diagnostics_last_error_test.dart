import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:saldovo/core/diagnostics/diagnostics_last_error.dart';
import 'package:saldovo/core/errors/app_failure.dart';

void main() {
  test('last error is reactive, overridable and clearable', () {
    final StreamController<LogRecord> controller =
        StreamController<LogRecord>.broadcast(sync: true);
    addTearDown(controller.close);
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        logRecordSourceProvider.overrideWithValue(() => controller.stream),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(diagnosticsLastErrorProvider), isNull);

    controller.add(
      LogRecord(
        Level.WARNING,
        'warning.with_error',
        'saldovo.test',
        Exception('12,50 € groceries'),
      ),
    );
    expect(container.read(diagnosticsLastErrorProvider), isNull);

    controller.add(
      LogRecord(Level.SEVERE, 'error.without_object', 'saldovo.test'),
    );
    expect(container.read(diagnosticsLastErrorProvider), isNull);

    controller.add(
      LogRecord(
        Level.SEVERE,
        'technical.event',
        'saldovo.test',
        Exception('12,50 € groceries at Girokonto'),
      ),
    );
    expect(container.read(diagnosticsLastErrorProvider), '_Exception');
    expect(
      container.read(diagnosticsLastErrorProvider),
      isNot(contains('12,50')),
    );

    controller.add(
      LogRecord(
        Level.SEVERE,
        'technical.event',
        'saldovo.test',
        const StorageFailure(),
      ),
    );
    expect(container.read(diagnosticsLastErrorProvider), 'StorageFailure');

    container.read(diagnosticsLastErrorProvider.notifier).clear();
    expect(container.read(diagnosticsLastErrorProvider), isNull);
  });
}
