// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'diagnostics_log_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(diagnosticsLogStore)
final diagnosticsLogStoreProvider = DiagnosticsLogStoreProvider._();

final class DiagnosticsLogStoreProvider
    extends
        $FunctionalProvider<
          DiagnosticsLogStore,
          DiagnosticsLogStore,
          DiagnosticsLogStore
        >
    with $Provider<DiagnosticsLogStore> {
  DiagnosticsLogStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'diagnosticsLogStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$diagnosticsLogStoreHash();

  @$internal
  @override
  $ProviderElement<DiagnosticsLogStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DiagnosticsLogStore create(Ref ref) {
    return diagnosticsLogStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DiagnosticsLogStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DiagnosticsLogStore>(value),
    );
  }
}

String _$diagnosticsLogStoreHash() =>
    r'89aeb9d972b060f85506122b559b0154756d5be3';
