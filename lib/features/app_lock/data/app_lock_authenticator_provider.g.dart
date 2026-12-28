// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lock_authenticator_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appLockAuthenticator)
final appLockAuthenticatorProvider = AppLockAuthenticatorProvider._();

final class AppLockAuthenticatorProvider
    extends
        $FunctionalProvider<
          AppLockAuthenticator,
          AppLockAuthenticator,
          AppLockAuthenticator
        >
    with $Provider<AppLockAuthenticator> {
  AppLockAuthenticatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLockAuthenticatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLockAuthenticatorHash();

  @$internal
  @override
  $ProviderElement<AppLockAuthenticator> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AppLockAuthenticator create(Ref ref) {
    return appLockAuthenticator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppLockAuthenticator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppLockAuthenticator>(value),
    );
  }
}

String _$appLockAuthenticatorHash() =>
    r'3217b4db421db64bb57f38d8881730b402fa6161';
