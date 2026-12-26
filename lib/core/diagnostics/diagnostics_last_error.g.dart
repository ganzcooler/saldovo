// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'diagnostics_last_error.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Default source: all records emitted by the logging package in-process.

@ProviderFor(logRecordSource)
final logRecordSourceProvider = LogRecordSourceProvider._();

/// Default source: all records emitted by the logging package in-process.

final class LogRecordSourceProvider
    extends
        $FunctionalProvider<LogRecordSource, LogRecordSource, LogRecordSource>
    with $Provider<LogRecordSource> {
  /// Default source: all records emitted by the logging package in-process.
  LogRecordSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'logRecordSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$logRecordSourceHash();

  @$internal
  @override
  $ProviderElement<LogRecordSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LogRecordSource create(Ref ref) {
    return logRecordSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LogRecordSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LogRecordSource>(value),
    );
  }
}

String _$logRecordSourceHash() => r'15247ccd16d4a25558042c80f91ab9198843574b';

/// Technical error type of the most recent error-level log record.
///
/// Only the type string is kept; exception objects and messages are never
/// retained so financial data cannot leak into diagnostics. The state is
/// reactive and lives in Riverpod, so `ProviderScope` overrides can inject a
/// custom [LogRecordSource] in tests.

@ProviderFor(DiagnosticsLastError)
final diagnosticsLastErrorProvider = DiagnosticsLastErrorProvider._();

/// Technical error type of the most recent error-level log record.
///
/// Only the type string is kept; exception objects and messages are never
/// retained so financial data cannot leak into diagnostics. The state is
/// reactive and lives in Riverpod, so `ProviderScope` overrides can inject a
/// custom [LogRecordSource] in tests.
final class DiagnosticsLastErrorProvider
    extends $NotifierProvider<DiagnosticsLastError, String?> {
  /// Technical error type of the most recent error-level log record.
  ///
  /// Only the type string is kept; exception objects and messages are never
  /// retained so financial data cannot leak into diagnostics. The state is
  /// reactive and lives in Riverpod, so `ProviderScope` overrides can inject a
  /// custom [LogRecordSource] in tests.
  DiagnosticsLastErrorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diagnosticsLastErrorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diagnosticsLastErrorHash();

  @$internal
  @override
  DiagnosticsLastError create() => DiagnosticsLastError();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$diagnosticsLastErrorHash() =>
    r'43ae503415c29752ffa832bd13464fad696091a6';

/// Technical error type of the most recent error-level log record.
///
/// Only the type string is kept; exception objects and messages are never
/// retained so financial data cannot leak into diagnostics. The state is
/// reactive and lives in Riverpod, so `ProviderScope` overrides can inject a
/// custom [LogRecordSource] in tests.

abstract class _$DiagnosticsLastError extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
