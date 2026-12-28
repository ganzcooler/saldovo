import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'capture_selection.g.dart';

/// Account preselected for the current capture modal session.
@Riverpod(keepAlive: false)
class CaptureSelection extends _$CaptureSelection {
  @override
  String? build() => null;

  void select(String accountId) {
    state = accountId;
  }
}
