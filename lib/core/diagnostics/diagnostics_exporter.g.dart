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
    r'113443dad5d56b4431294bb9a0de971d13f01bda';
