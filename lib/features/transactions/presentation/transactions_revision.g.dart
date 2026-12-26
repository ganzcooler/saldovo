// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transactions_revision.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Monotonic revision bumped after capture saves or undoes a booking so screens
/// with manually loaded transaction lists can reload.

@ProviderFor(TransactionsRevision)
final transactionsRevisionProvider = TransactionsRevisionProvider._();

/// Monotonic revision bumped after capture saves or undoes a booking so screens
/// with manually loaded transaction lists can reload.
final class TransactionsRevisionProvider
    extends $NotifierProvider<TransactionsRevision, int> {
  /// Monotonic revision bumped after capture saves or undoes a booking so screens
  /// with manually loaded transaction lists can reload.
  TransactionsRevisionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'transactionsRevisionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$transactionsRevisionHash();

  @$internal
  @override
  TransactionsRevision create() => TransactionsRevision();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$transactionsRevisionHash() =>
    r'5bc4af42453425c6ca9d392309d0317f8d145972';

/// Monotonic revision bumped after capture saves or undoes a booking so screens
/// with manually loaded transaction lists can reload.

abstract class _$TransactionsRevision extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
