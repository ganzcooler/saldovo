// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'csv_file_picker_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(csvFilePicker)
final csvFilePickerProvider = CsvFilePickerProvider._();

final class CsvFilePickerProvider
    extends $FunctionalProvider<CsvFilePicker, CsvFilePicker, CsvFilePicker>
    with $Provider<CsvFilePicker> {
  CsvFilePickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'csvFilePickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$csvFilePickerHash();

  @$internal
  @override
  $ProviderElement<CsvFilePicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CsvFilePicker create(Ref ref) {
    return csvFilePicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CsvFilePicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CsvFilePicker>(value),
    );
  }
}

String _$csvFilePickerHash() => r'f4989b7aefdfe7976136aa7ada61a71a0febe905';
