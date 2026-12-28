// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'system_settings_launcher_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(systemSettingsLauncher)
final systemSettingsLauncherProvider = SystemSettingsLauncherProvider._();

final class SystemSettingsLauncherProvider
    extends
        $FunctionalProvider<
          SystemSettingsLauncher,
          SystemSettingsLauncher,
          SystemSettingsLauncher
        >
    with $Provider<SystemSettingsLauncher> {
  SystemSettingsLauncherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemSettingsLauncherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemSettingsLauncherHash();

  @$internal
  @override
  $ProviderElement<SystemSettingsLauncher> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SystemSettingsLauncher create(Ref ref) {
    return systemSettingsLauncher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemSettingsLauncher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemSettingsLauncher>(value),
    );
  }
}

String _$systemSettingsLauncherHash() =>
    r'49b539a701fcf6bc8135cb7ff9031310978b456a';
