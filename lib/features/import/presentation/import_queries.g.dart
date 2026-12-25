// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'import_queries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(importHistory)
final importHistoryProvider = ImportHistoryProvider._();

final class ImportHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<ImportHistoryData>,
          ImportHistoryData,
          FutureOr<ImportHistoryData>
        >
    with
        $FutureModifier<ImportHistoryData>,
        $FutureProvider<ImportHistoryData> {
  ImportHistoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'importHistoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$importHistoryHash();

  @$internal
  @override
  $FutureProviderElement<ImportHistoryData> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ImportHistoryData> create(Ref ref) {
    return importHistory(ref);
  }
}

String _$importHistoryHash() => r'5b190063e334f65e5876329a02f740a42032f0a0';

@ProviderFor(importBatchDetail)
final importBatchDetailProvider = ImportBatchDetailFamily._();

final class ImportBatchDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<ImportBatchDetailData?>,
          ImportBatchDetailData?,
          FutureOr<ImportBatchDetailData?>
        >
    with
        $FutureModifier<ImportBatchDetailData?>,
        $FutureProvider<ImportBatchDetailData?> {
  ImportBatchDetailProvider._({
    required ImportBatchDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'importBatchDetailProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$importBatchDetailHash();

  @override
  String toString() {
    return r'importBatchDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ImportBatchDetailData?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ImportBatchDetailData?> create(Ref ref) {
    final argument = this.argument as String;
    return importBatchDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ImportBatchDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$importBatchDetailHash() => r'2f57a18d09b0af470cc6a5dec56fc6a504d43219';

final class ImportBatchDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ImportBatchDetailData?>, String> {
  ImportBatchDetailFamily._()
    : super(
        retry: _noRetry,
        name: r'importBatchDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  ImportBatchDetailProvider call(String batchId) =>
      ImportBatchDetailProvider._(argument: batchId, from: this);

  @override
  String toString() => r'importBatchDetailProvider';
}

/// Resolves accounts/categories for the wizard account and mapping steps.

@ProviderFor(importWizardAccounts)
final importWizardAccountsProvider = ImportWizardAccountsProvider._();

/// Resolves accounts/categories for the wizard account and mapping steps.

final class ImportWizardAccountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<({List<Account> accounts})>,
          ({List<Account> accounts}),
          FutureOr<({List<Account> accounts})>
        >
    with
        $FutureModifier<({List<Account> accounts})>,
        $FutureProvider<({List<Account> accounts})> {
  /// Resolves accounts/categories for the wizard account and mapping steps.
  ImportWizardAccountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'importWizardAccountsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$importWizardAccountsHash();

  @$internal
  @override
  $FutureProviderElement<({List<Account> accounts})> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<({List<Account> accounts})> create(Ref ref) {
    return importWizardAccounts(ref);
  }
}

String _$importWizardAccountsHash() =>
    r'10a43d2388301fdf5017d8b378c917d945086d25';
