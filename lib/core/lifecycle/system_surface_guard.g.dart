// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'system_surface_guard.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(systemSurfaceGuard)
final systemSurfaceGuardProvider = SystemSurfaceGuardProvider._();

final class SystemSurfaceGuardProvider
    extends
        $FunctionalProvider<
          SystemSurfaceGuard,
          SystemSurfaceGuard,
          SystemSurfaceGuard
        >
    with $Provider<SystemSurfaceGuard> {
  SystemSurfaceGuardProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemSurfaceGuardProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemSurfaceGuardHash();

  @$internal
  @override
  $ProviderElement<SystemSurfaceGuard> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SystemSurfaceGuard create(Ref ref) {
    return systemSurfaceGuard(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemSurfaceGuard value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemSurfaceGuard>(value),
    );
  }
}

String _$systemSurfaceGuardHash() =>
    r'ae4cc8ffe3667d4a441eff78a7e6cb505b1f9f43';
