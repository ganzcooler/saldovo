import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:saldovo/core/app_info/app_info.dart';
import 'package:saldovo/core/app_info/app_info_providers.dart';
import 'package:saldovo/core/logging/app_logger.dart';
import 'package:saldovo/core/logging/log_formatter.dart';
import 'package:saldovo/core/logging/log_sinks.dart';
import 'package:saldovo/features/settings/data/app_info_provider.dart';

class _CapturingSink implements LogSink {
  final List<LogRecord> records = <LogRecord>[];

  @override
  void write(LogRecord record) => records.add(record);
}

class _AppInfoReader implements AppInfoReader {
  _AppInfoReader({this.info, this.error});

  final AppInfo? info;
  final Object? error;
  int calls = 0;

  @override
  Future<AppInfo> read() async {
    calls++;
    if (error != null) {
      throw error!;
    }
    return info!;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(AppLogging.resetForTesting);

  test('returns installed version and build information', () async {
    final _AppInfoReader reader = _AppInfoReader(
      info: const AppInfo(version: '1.2.3', buildNumber: 42),
    );
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[appInfoReaderProvider.overrideWithValue(reader)],
    );
    addTearDown(container.dispose);

    final AppInfo? info = await container.read(appInfoProvider.future);
    expect(info?.version, '1.2.3');
    expect(info?.buildNumber, 42);
  });

  test('expected unavailable-platform failures degrade silently', () async {
    for (final Object error in <Object>[
      MissingPluginException('no package_info plugin'),
      PlatformException(code: 'unavailable'),
    ]) {
      final _CapturingSink sink = _CapturingSink();
      AppLogging.configureForTesting(sinks: <LogSink>[sink]);
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          appInfoReaderProvider.overrideWithValue(_AppInfoReader(error: error)),
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(appInfoProvider.future), isNull);
      expect(sink.records, isEmpty);
    }
  });

  test('unexpected failures are logged by technical type without messages '
      'and still degrade to null', () async {
    final _CapturingSink sink = _CapturingSink();
    AppLogging.configureForTesting(sinks: <LogSink>[sink]);
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        appInfoReaderProvider.overrideWithValue(
          _AppInfoReader(error: Exception('Konto Geheim 123,45 €')),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(await container.read(appInfoProvider.future), isNull);
    expect(sink.records, hasLength(1));
    final LogRecord record = sink.records.single;
    expect(record.level, Level.SEVERE);
    expect(record.message, 'app_info.load_failed');
    final String line = formatLogRecord(record);
    expect(line, contains('error=_Exception'));
    expect(line, isNot(contains('Geheim')));
    expect(line, isNot(contains('123,45')));
  });
}
