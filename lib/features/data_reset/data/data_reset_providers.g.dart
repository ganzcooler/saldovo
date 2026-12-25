// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'data_reset_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(dataResetStore)
final dataResetStoreProvider = DataResetStoreProvider._();

final class DataResetStoreProvider
    extends $FunctionalProvider<DataResetStore, DataResetStore, DataResetStore>
    with $Provider<DataResetStore> {
  DataResetStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dataResetStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dataResetStoreHash();

  @$internal
  @override
  $ProviderElement<DataResetStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DataResetStore create(Ref ref) {
    return dataResetStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DataResetStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DataResetStore>(value),
    );
  }
}

String _$dataResetStoreHash() => r'c2aa30cd2a58e9b04a2a3eedca249d2c6ccf5e46';

@ProviderFor(dataResetRunner)
final dataResetRunnerProvider = DataResetRunnerProvider._();

final class DataResetRunnerProvider
    extends
        $FunctionalProvider<DataResetRunner, DataResetRunner, DataResetRunner>
    with $Provider<DataResetRunner> {
  DataResetRunnerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dataResetRunnerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dataResetRunnerHash();

  @$internal
  @override
  $ProviderElement<DataResetRunner> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DataResetRunner create(Ref ref) {
    return dataResetRunner(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DataResetRunner value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DataResetRunner>(value),
    );
  }
}

String _$dataResetRunnerHash() => r'f4c4b136fd6432370988bbadcfac9a16b7a31ab8';
