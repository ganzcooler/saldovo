import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/lifecycle/system_surface_guard.dart';
import 'file_picker_csv_file_picker.dart';
import '../domain/csv_file_picker.dart';
import '../domain/csv_models.dart';

part 'csv_file_picker_provider.g.dart';

@Riverpod(keepAlive: true)
CsvFilePicker csvFilePicker(Ref ref) {
  return _GuardedCsvFilePicker(
    const FilePickerCsvFilePicker(),
    ref.watch(systemSurfaceGuardProvider),
  );
}

/// Marks the SAF picker as an active system surface so App Lock does not lock
/// while the picker is open.
class _GuardedCsvFilePicker implements CsvFilePicker {
  const _GuardedCsvFilePicker(this._delegate, this._guard);

  final CsvFilePicker _delegate;
  final SystemSurfaceGuard _guard;

  @override
  Future<CsvPickedFile?> pickCsvFile() {
    return _guard.run(_delegate.pickCsvFile);
  }
}
