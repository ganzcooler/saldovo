// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_info_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appInfoReader)
final appInfoReaderProvider = AppInfoReaderProvider._();

final class AppInfoReaderProvider
    extends $FunctionalProvider<AppInfoReader, AppInfoReader, AppInfoReader>
    with $Provider<AppInfoReader> {
  AppInfoReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appInfoReaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appInfoReaderHash();

  @$internal
  @override
  $ProviderElement<AppInfoReader> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppInfoReader create(Ref ref) {
    return appInfoReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppInfoReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppInfoReader>(value),
    );
  }
}

String _$appInfoReaderHash() => r'b730ce5b23f317fecf93c7c529c07a54ddff1c66';
