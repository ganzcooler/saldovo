// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lock_gate_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(appLockGate)
final appLockGateProvider = AppLockGateProvider._();

final class AppLockGateProvider
    extends $FunctionalProvider<AppLockGate, AppLockGate, AppLockGate>
    with $Provider<AppLockGate> {
  AppLockGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLockGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLockGateHash();

  @$internal
  @override
  $ProviderElement<AppLockGate> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppLockGate create(Ref ref) {
    return appLockGate(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppLockGate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppLockGate>(value),
    );
  }
}

String _$appLockGateHash() => r'f7e34c0adb79cd87ab432698d3eeb7417ab59aae';
