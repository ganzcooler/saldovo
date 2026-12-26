import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'transactions_revision.g.dart';

/// Monotonic revision bumped after capture saves or undoes a booking so screens
/// with manually loaded transaction lists can reload.
@Riverpod(keepAlive: true)
class TransactionsRevision extends _$TransactionsRevision {
  @override
  int build() => 0;

  void bump() {
    state = state + 1;
  }
}
