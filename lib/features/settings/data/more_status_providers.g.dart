// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'more_status_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Last explicit backup timestamp shown on the More hub.
///
/// Kept behind the settings data layer so presentation does not import the
/// backup feature's data providers directly; invalidation of [lastBackupAt]
/// propagates here automatically.

@ProviderFor(moreLastBackupAt)
final moreLastBackupAtProvider = MoreLastBackupAtProvider._();

/// Last explicit backup timestamp shown on the More hub.
///
/// Kept behind the settings data layer so presentation does not import the
/// backup feature's data providers directly; invalidation of [lastBackupAt]
/// propagates here automatically.

final class MoreLastBackupAtProvider
    extends
        $FunctionalProvider<
          AsyncValue<DateTime?>,
          DateTime?,
          FutureOr<DateTime?>
        >
    with $FutureModifier<DateTime?>, $FutureProvider<DateTime?> {
  /// Last explicit backup timestamp shown on the More hub.
  ///
  /// Kept behind the settings data layer so presentation does not import the
  /// backup feature's data providers directly; invalidation of [lastBackupAt]
  /// propagates here automatically.
  MoreLastBackupAtProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'moreLastBackupAtProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$moreLastBackupAtHash();

  @$internal
  @override
  $FutureProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<DateTime?> create(Ref ref) {
    return moreLastBackupAt(ref);
  }
}

String _$moreLastBackupAtHash() => r'3fa1ff674dc63cd6c9c13358d84329d96214fed9';
