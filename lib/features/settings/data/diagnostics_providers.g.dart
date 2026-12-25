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

/// Auto-disposed so reopening Diagnose after data mutations reloads fresh
/// counts instead of showing the previous session's snapshot.

@ProviderFor(diagnosticsCounts)
final diagnosticsCountsProvider = DiagnosticsCountsProvider._();

/// Auto-disposed so reopening Diagnose after data mutations reloads fresh
/// counts instead of showing the previous session's snapshot.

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
  /// Auto-disposed so reopening Diagnose after data mutations reloads fresh
  /// counts instead of showing the previous session's snapshot.
  DiagnosticsCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'diagnosticsCountsProvider',
        isAutoDispose: true,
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

String _$diagnosticsCountsHash() => r'4ab5dd5e82bee73bfd13cb92c252feeb7385302e';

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

/// Auto-disposed so reopening Diagnose after logging activity (or deleting
/// logs) reads the current files instead of a cached snapshot.

@ProviderFor(diagnosticsLogs)
final diagnosticsLogsProvider = DiagnosticsLogsProvider._();

/// Auto-disposed so reopening Diagnose after logging activity (or deleting
/// logs) reads the current files instead of a cached snapshot.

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
  /// Auto-disposed so reopening Diagnose after logging activity (or deleting
  /// logs) reads the current files instead of a cached snapshot.
  DiagnosticsLogsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'diagnosticsLogsProvider',
        isAutoDispose: true,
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

String _$diagnosticsLogsHash() => r'8950ef76fa5ebf30d617f34e839dc9fc47a58133';
