// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lock_settings_repository_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appLockSettingsRepository)
final appLockSettingsRepositoryProvider = AppLockSettingsRepositoryProvider._();

final class AppLockSettingsRepositoryProvider
    extends
        $FunctionalProvider<
          AppLockSettingsRepository,
          AppLockSettingsRepository,
          AppLockSettingsRepository
        >
    with $Provider<AppLockSettingsRepository> {
  AppLockSettingsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLockSettingsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLockSettingsRepositoryHash();

  @$internal
  @override
  $ProviderElement<AppLockSettingsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AppLockSettingsRepository create(Ref ref) {
    return appLockSettingsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppLockSettingsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppLockSettingsRepository>(value),
    );
  }
}

String _$appLockSettingsRepositoryHash() =>
    r'990a1be66686524b2c5b580508c417818d5d739c';
