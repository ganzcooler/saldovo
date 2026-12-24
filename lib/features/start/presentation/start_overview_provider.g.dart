// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_overview_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Aggregate start-page snapshot for the local date [date] (`YYYY-MM-DD`).

@ProviderFor(startOverview)
final startOverviewProvider = StartOverviewFamily._();

/// Aggregate start-page snapshot for the local date [date] (`YYYY-MM-DD`).

final class StartOverviewProvider
    extends
        $FunctionalProvider<
          AsyncValue<StartOverview>,
          StartOverview,
          FutureOr<StartOverview>
        >
    with $FutureModifier<StartOverview>, $FutureProvider<StartOverview> {
  /// Aggregate start-page snapshot for the local date [date] (`YYYY-MM-DD`).
  StartOverviewProvider._({
    required StartOverviewFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'startOverviewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$startOverviewHash();

  @override
  String toString() {
    return r'startOverviewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<StartOverview> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<StartOverview> create(Ref ref) {
    final argument = this.argument as String;
    return startOverview(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StartOverviewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$startOverviewHash() => r'84a2d9695b9133327b5bb4d836ca6387d0c073f3';

/// Aggregate start-page snapshot for the local date [date] (`YYYY-MM-DD`).

final class StartOverviewFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<StartOverview>, String> {
  StartOverviewFamily._()
    : super(
        retry: _noRetry,
        name: r'startOverviewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Aggregate start-page snapshot for the local date [date] (`YYYY-MM-DD`).

  StartOverviewProvider call(String date) =>
      StartOverviewProvider._(argument: date, from: this);

  @override
  String toString() => r'startOverviewProvider';
}
