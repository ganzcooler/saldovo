// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'diagnostics_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(diagnosticsCountsReader)
final diagnosticsCountsReaderProvider = DiagnosticsCountsReaderProvider._();

final class DiagnosticsCountsReaderProvider
    extends
        $FunctionalProvider<
          DiagnosticsCountsReader,
          DiagnosticsCountsReader,
          DiagnosticsCountsReader
        >
    with $Provider<DiagnosticsCountsReader> {
  DiagnosticsCountsReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diagnosticsCountsReaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diagnosticsCountsReaderHash();

  @$internal
  @override
  $ProviderElement<DiagnosticsCountsReader> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DiagnosticsCountsReader create(Ref ref) {
    return diagnosticsCountsReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DiagnosticsCountsReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DiagnosticsCountsReader>(value),
    );
  }
}

String _$diagnosticsCountsReaderHash() =>
    r'0d902d9db7a84262471ed9e9e7c2f1c0c3652389';

@ProviderFor(diagnosticsCounts)
final diagnosticsCountsProvider = DiagnosticsCountsProvider._();

final class DiagnosticsCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<DiagnosticsCounts>,
          DiagnosticsCounts,
          FutureOr<DiagnosticsCounts>
        >
    with
        $FutureModifier<DiagnosticsCounts>,
        $FutureProvider<DiagnosticsCounts> {
  DiagnosticsCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diagnosticsCountsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diagnosticsCountsHash();

  @$internal
  @override
  $FutureProviderElement<DiagnosticsCounts> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DiagnosticsCounts> create(Ref ref) {
    return diagnosticsCounts(ref);
  }
}

String _$diagnosticsCountsHash() => r'bb924fc78e4e7a846c2774705891b1800a68dc73';

@ProviderFor(diagnosticsSchemaVersion)
final diagnosticsSchemaVersionProvider = DiagnosticsSchemaVersionProvider._();

final class DiagnosticsSchemaVersionProvider
    extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  DiagnosticsSchemaVersionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diagnosticsSchemaVersionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diagnosticsSchemaVersionHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return diagnosticsSchemaVersion(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$diagnosticsSchemaVersionHash() =>
    r'780d06c4086c7828242ef84374d146b4376fea48';

@ProviderFor(diagnosticsLogs)
final diagnosticsLogsProvider = DiagnosticsLogsProvider._();

final class DiagnosticsLogsProvider
    extends
        $FunctionalProvider<
          AsyncValue<DiagnosticsLogSummary>,
          DiagnosticsLogSummary,
          FutureOr<DiagnosticsLogSummary>
        >
    with
        $FutureModifier<DiagnosticsLogSummary>,
        $FutureProvider<DiagnosticsLogSummary> {
  DiagnosticsLogsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diagnosticsLogsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diagnosticsLogsHash();

  @$internal
  @override
  $FutureProviderElement<DiagnosticsLogSummary> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DiagnosticsLogSummary> create(Ref ref) {
    return diagnosticsLogs(ref);
  }
}

String _$diagnosticsLogsHash() => r'bda217ef3725e7edf6f4e18845d6fa80649c92e1';
