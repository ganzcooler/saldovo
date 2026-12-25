// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'license_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appLicenseRepository)
final appLicenseRepositoryProvider = AppLicenseRepositoryProvider._();

final class AppLicenseRepositoryProvider
    extends
        $FunctionalProvider<
          AppLicenseRepository,
          AppLicenseRepository,
          AppLicenseRepository
        >
    with $Provider<AppLicenseRepository> {
  AppLicenseRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLicenseRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLicenseRepositoryHash();

  @$internal
  @override
  $ProviderElement<AppLicenseRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AppLicenseRepository create(Ref ref) {
    return appLicenseRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppLicenseRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppLicenseRepository>(value),
    );
  }
}

String _$appLicenseRepositoryHash() =>
    r'82426c545833c725adcbff98ceb6088cb956e246';

@ProviderFor(appLicenses)
final appLicensesProvider = AppLicensesProvider._();

final class AppLicensesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AppLicenseEntry>>,
          List<AppLicenseEntry>,
          FutureOr<List<AppLicenseEntry>>
        >
    with
        $FutureModifier<List<AppLicenseEntry>>,
        $FutureProvider<List<AppLicenseEntry>> {
  AppLicensesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'appLicensesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLicensesHash();

  @$internal
  @override
  $FutureProviderElement<List<AppLicenseEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<AppLicenseEntry>> create(Ref ref) {
    return appLicenses(ref);
  }
}

String _$appLicensesHash() => r'83c3c0efbdef577f971e3a3fa2ad1dc1caa114ed';
