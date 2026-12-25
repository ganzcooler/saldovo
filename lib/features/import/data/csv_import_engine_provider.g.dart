// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'csv_import_engine_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(csvImportEngine)
final csvImportEngineProvider = CsvImportEngineProvider._();

final class CsvImportEngineProvider
    extends
        $FunctionalProvider<CsvImportEngine, CsvImportEngine, CsvImportEngine>
    with $Provider<CsvImportEngine> {
  CsvImportEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'csvImportEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$csvImportEngineHash();

  @$internal
  @override
  $ProviderElement<CsvImportEngine> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CsvImportEngine create(Ref ref) {
    return csvImportEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CsvImportEngine value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CsvImportEngine>(value),
    );
  }
}

String _$csvImportEngineHash() => r'412c7e00303887735f258c6396d588823f9c15ed';
