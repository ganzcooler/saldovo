import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:saldovo/core/diagnostics/diagnostics_last_error.dart';
import 'package:saldovo/core/errors/global_error_handlers.dart';
import 'package:saldovo/core/logging/app_logger.dart';
import 'package:saldovo/core/logging/log_formatter.dart';
import 'package:saldovo/core/logging/log_sinks.dart';
import 'package:saldovo/core/widgets/app_unexpected_error_view.dart';

class _CapturingSink implements LogSink {
  final List<LogRecord> records = <LogRecord>[];

  @override
  void write(LogRecord record) => records.add(record);
}

void main() {
  tearDown(() {
    AppLogging.resetForTesting();
  });

  test(
    'error logging records only the technical error type for diagnostics',
    () async {
      AppLogging.configureForTesting(sinks: <LogSink>[]);
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(diagnosticsLastErrorProvider);
      AppLogger('test').error(
        'technical.event',
        error: Exception('12,50 € groceries at Girokonto'),
      );
      await Future<void>.delayed(Duration.zero);
      final String? lastErrorType = container.read(
        diagnosticsLastErrorProvider,
      );
      expect(lastErrorType, '_Exception');
      expect(lastErrorType, isNot(contains('12,50')));
      expect(lastErrorType, isNot(contains('Girokonto')));
    },
  );

  test(
    'configureForApp configures console logging outside release builds',
    () async {
      await AppLogging.configureForApp();
      expect(AppLogging.isConfigured, isTrue);
      expect(Logger.root.level, Level.INFO);
    },
  );

  test('formatter writes technical error type only, never error text', () {
    final LogRecord record = LogRecord(
      Level.WARNING,
      'technical.event',
      'saldovo.test',
      Exception('12,50 € groceries at Girokonto'),
      StackTrace.current,
    );
    final String line = formatLogRecord(record);
    expect(line, contains('technical.event'));
    expect(line, contains('[WARNING]'));
    expect(line, contains('error=_Exception'));
    expect(line, isNot(contains('12,50')));
    expect(line, isNot(contains('groceries')));
    expect(line, isNot(contains('Girokonto')));
  });

  test('debug console logging includes info and higher', () async {
    final List<String> lines = <String>[];
    AppLogging.configureConsole(writer: lines.add);
    final AppLogger logger = AppLogger('test');
    logger.info('debug.info');
    logger.warning('debug.warning');
    logger.error('debug.error');
    await Future<void>.delayed(Duration.zero);

    expect(lines.length, 3);
    expect(lines[0], contains('debug.info'));
    expect(lines[0], contains('[INFO]'));
    expect(lines[1], contains('debug.warning'));
    expect(lines[2], contains('debug.error'));
  });

  test(
    'release logging writes warnings/errors to local files, not info',
    () async {
      final Directory dir = await Directory.systemTemp.createTemp(
        'saldovo_log',
      );
      addTearDown(() => dir.delete(recursive: true));

      AppLogging.configureRelease(Directory('${dir.path}/logs'));
      final AppLogger logger = AppLogger('test');
      logger.info('release.info');
      logger.warning('release.warning', error: Exception('12,50 €'));
      logger.error('release.error');
      await Future<void>.delayed(Duration.zero);

      final RotatingFileLogSink sink = RotatingFileLogSink(
        directory: Directory('${dir.path}/logs'),
      );
      final List<File> files = sink.files;
      expect(files, hasLength(1));
      final String content = files.single.readAsStringSync();
      expect(content, isNot(contains('release.info')));
      expect(content, contains('release.warning'));
      expect(content, contains('release.error'));
      expect(content, isNot(contains('12,50')));
    },
  );

  test(
    'rotating sink respects file budget and overwrites oldest data',
    () async {
      final Directory dir = await Directory.systemTemp.createTemp(
        'saldovo_rot',
      );
      addTearDown(() => dir.delete(recursive: true));

      final RotatingFileLogSink sink = RotatingFileLogSink(
        directory: dir,
        maxFileBytes: 220,
        maxFiles: 3,
      );
      for (int i = 0; i < 30; i++) {
        sink.write(LogRecord(Level.WARNING, 'event.marker.$i', 'saldovo.test'));
      }

      final List<File> files = sink.files;
      expect(files.length, lessThanOrEqualTo(3));
      int total = 0;
      final StringBuffer all = StringBuffer();
      for (final File file in files) {
        final int length = file.lengthSync();
        expect(length, lessThanOrEqualTo(220));
        total += length;
        all.write(file.readAsStringSync());
      }
      expect(total, lessThanOrEqualTo(3 * 220));
      expect(all.toString(), contains('event.marker.29'));
      expect(all.toString(), isNot(contains('event.marker.0')));
    },
  );

  test('default rotation budget is 20 MiB across four files', () {
    expect(RotatingFileLogSink.defaultMaxFiles, 4);
    expect(
      RotatingFileLogSink.defaultMaxFileBytes *
          RotatingFileLogSink.defaultMaxFiles,
      RotatingFileLogSink.totalBudgetBytes,
    );
    expect(RotatingFileLogSink.totalBudgetBytes, 20 * 1024 * 1024);
  });

  testWidgets('unexpected errors show generic message and log without data', (
    WidgetTester tester,
  ) async {
    final _CapturingSink sink = _CapturingSink();
    AppLogging.configureForTesting(sinks: <LogSink>[sink]);
    final FlutterExceptionHandler? previousOnError = FlutterError.onError;
    final ErrorWidgetBuilder previousBuilder = ErrorWidget.builder;
    final ErrorCallback? previousPlatform = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = previousOnError;
      ErrorWidget.builder = previousBuilder;
      PlatformDispatcher.instance.onError = previousPlatform;
    });

    installGlobalErrorHandlers(logger: AppLogger('test'));
    final FlutterErrorDetails details = FlutterErrorDetails(
      exception: Exception('12,50 € groceries at Girokonto'),
      stack: StackTrace.current,
    );
    FlutterError.onError!(details);
    await tester.pump();

    expect(sink.records, isNotEmpty);
    final String line = formatLogRecord(sink.records.last);
    expect(line, contains('ui.uncaught_error'));
    expect(line, isNot(contains('12,50')));
    expect(line, isNot(contains('groceries')));
    expect(line, isNot(contains('Girokonto')));

    final Widget fallback = ErrorWidget.builder(details);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: fallback)));
    final AppUnexpectedErrorView view = tester.widget<AppUnexpectedErrorView>(
      find.byType(AppUnexpectedErrorView),
    );
    expect(view.message, AppUnexpectedErrorView.fallbackMessage);
    expect(view.message, isNot(contains('12,50')));
    expect(find.text(AppUnexpectedErrorView.fallbackMessage), findsOneWidget);
  });
}
