import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'budget_revision.g.dart';

/// Monotonic revision bumped after budget versions are created, changed or
/// deleted so derived screens (e.g. the monthly report) recompute.
@Riverpod(keepAlive: true)
class BudgetsRevision extends _$BudgetsRevision {
  @override
  int build() => 0;

  void bump() {
    state = state + 1;
  }
}
