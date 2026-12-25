// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'import_storage_preflight_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(importStoragePreflight)
final importStoragePreflightProvider = ImportStoragePreflightProvider._();

final class ImportStoragePreflightProvider
    extends
        $FunctionalProvider<
          ImportStoragePreflight,
          ImportStoragePreflight,
          ImportStoragePreflight
        >
    with $Provider<ImportStoragePreflight> {
  ImportStoragePreflightProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'importStoragePreflightProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$importStoragePreflightHash();

  @$internal
  @override
  $ProviderElement<ImportStoragePreflight> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ImportStoragePreflight create(Ref ref) {
    return importStoragePreflight(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ImportStoragePreflight value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ImportStoragePreflight>(value),
    );
  }
}

String _$importStoragePreflightHash() =>
    r'6c4d09ec56949f8b1f99d2a7ae37c6d1a858ad4a';
