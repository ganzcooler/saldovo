// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'last_error_tracker.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Technical last error object for diagnostics; never rendered raw.

@ProviderFor(diagnosticsLastError)
final diagnosticsLastErrorProvider = DiagnosticsLastErrorProvider._();

/// Technical last error object for diagnostics; never rendered raw.

final class DiagnosticsLastErrorProvider
    extends $FunctionalProvider<Object?, Object?, Object?>
    with $Provider<Object?> {
  /// Technical last error object for diagnostics; never rendered raw.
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
  $ProviderElement<Object?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Object? create(Ref ref) {
    return diagnosticsLastError(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Object? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Object?>(value),
    );
  }
}

String _$diagnosticsLastErrorHash() =>
    r'cfd328f98da540c90921ca3069847ab47511bb8e';
