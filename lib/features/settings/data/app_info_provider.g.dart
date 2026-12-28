// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_info_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Reads the installed app version/build for the More hub and diagnostics.
///
/// Expected unavailable-platform failures degrade to a null value so the UI
/// can show the em dash without blocking navigation. Unexpected failures are
/// logged by technical error type only and also degrade to the em dash.

@ProviderFor(appInfo)
final appInfoProvider = AppInfoProvider._();

/// Reads the installed app version/build for the More hub and diagnostics.
///
/// Expected unavailable-platform failures degrade to a null value so the UI
/// can show the em dash without blocking navigation. Unexpected failures are
/// logged by technical error type only and also degrade to the em dash.

final class AppInfoProvider
    extends
        $FunctionalProvider<AsyncValue<AppInfo?>, AppInfo?, FutureOr<AppInfo?>>
    with $FutureModifier<AppInfo?>, $FutureProvider<AppInfo?> {
  /// Reads the installed app version/build for the More hub and diagnostics.
  ///
  /// Expected unavailable-platform failures degrade to a null value so the UI
  /// can show the em dash without blocking navigation. Unexpected failures are
  /// logged by technical error type only and also degrade to the em dash.
  AppInfoProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'appInfoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appInfoHash();

  @$internal
  @override
  $FutureProviderElement<AppInfo?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<AppInfo?> create(Ref ref) {
    return appInfo(ref);
  }
}

String _$appInfoHash() => r'502a34e214deeb6a63cd787933bbe3f96bcc6b55';
