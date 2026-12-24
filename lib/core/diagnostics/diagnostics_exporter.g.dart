// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'diagnostics_exporter.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(diagnosticsExporter)
final diagnosticsExporterProvider = DiagnosticsExporterProvider._();

final class DiagnosticsExporterProvider
    extends
        $FunctionalProvider<
          DiagnosticsExporter,
          DiagnosticsExporter,
          DiagnosticsExporter
        >
    with $Provider<DiagnosticsExporter> {
  DiagnosticsExporterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diagnosticsExporterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diagnosticsExporterHash();

  @$internal
  @override
  $ProviderElement<DiagnosticsExporter> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DiagnosticsExporter create(Ref ref) {
    return diagnosticsExporter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DiagnosticsExporter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DiagnosticsExporter>(value),
    );
  }
}

String _$diagnosticsExporterHash() =>
    r'52c8328eff0d33d0e5a04c63676983c623bdf93c';
