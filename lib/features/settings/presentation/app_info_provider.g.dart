// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_info_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Reads the installed app version/build for the More hub and diagnostics.
///
/// Unavailable platform information degrades to a null value so the UI can
/// show the em dash without blocking navigation.

@ProviderFor(appInfo)
final appInfoProvider = AppInfoProvider._();

/// Reads the installed app version/build for the More hub and diagnostics.
///
/// Unavailable platform information degrades to a null value so the UI can
/// show the em dash without blocking navigation.

final class AppInfoProvider
    extends
        $FunctionalProvider<
          AsyncValue<BackupAppInfo?>,
          BackupAppInfo?,
          FutureOr<BackupAppInfo?>
        >
    with $FutureModifier<BackupAppInfo?>, $FutureProvider<BackupAppInfo?> {
  /// Reads the installed app version/build for the More hub and diagnostics.
  ///
  /// Unavailable platform information degrades to a null value so the UI can
  /// show the em dash without blocking navigation.
  AppInfoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appInfoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appInfoHash();

  @$internal
  @override
  $FutureProviderElement<BackupAppInfo?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BackupAppInfo?> create(Ref ref) {
    return appInfo(ref);
  }
}

String _$appInfoHash() => r'a0a2a15110269e5cc0a682bf58caaade37c64051';
