// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurring_catchup_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Local clock used by app-level catch-up triggers; overridable in tests.

@ProviderFor(recurringCatchUpClock)
final recurringCatchUpClockProvider = RecurringCatchUpClockProvider._();

/// Local clock used by app-level catch-up triggers; overridable in tests.

final class RecurringCatchUpClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// Local clock used by app-level catch-up triggers; overridable in tests.
  RecurringCatchUpClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recurringCatchUpClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recurringCatchUpClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return recurringCatchUpClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$recurringCatchUpClockHash() =>
    r'8426faf40c138243c1ea6d98d111a012905107dd';

/// Serialized entry point for all recurring catch-up triggers.
///
/// Failures stay silent at start/resume (logged only) but remain visible as a
/// non-blocking retry banner in the rule management screen until a later run
/// succeeds.

@ProviderFor(RecurringCatchUpController)
final recurringCatchUpControllerProvider =
    RecurringCatchUpControllerProvider._();

/// Serialized entry point for all recurring catch-up triggers.
///
/// Failures stay silent at start/resume (logged only) but remain visible as a
/// non-blocking retry banner in the rule management screen until a later run
/// succeeds.
final class RecurringCatchUpControllerProvider
    extends
        $NotifierProvider<RecurringCatchUpController, RecurringCatchUpState> {
  /// Serialized entry point for all recurring catch-up triggers.
  ///
  /// Failures stay silent at start/resume (logged only) but remain visible as a
  /// non-blocking retry banner in the rule management screen until a later run
  /// succeeds.
  RecurringCatchUpControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recurringCatchUpControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recurringCatchUpControllerHash();

  @$internal
  @override
  RecurringCatchUpController create() => RecurringCatchUpController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecurringCatchUpState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecurringCatchUpState>(value),
    );
  }
}

String _$recurringCatchUpControllerHash() =>
    r'b164cfcf997d525edec3340cc66cd4535caf4670';

/// Serialized entry point for all recurring catch-up triggers.
///
/// Failures stay silent at start/resume (logged only) but remain visible as a
/// non-blocking retry banner in the rule management screen until a later run
/// succeeds.

abstract class _$RecurringCatchUpController
    extends $Notifier<RecurringCatchUpState> {
  RecurringCatchUpState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RecurringCatchUpState, RecurringCatchUpState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RecurringCatchUpState, RecurringCatchUpState>,
              RecurringCatchUpState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
