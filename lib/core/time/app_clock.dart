import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_clock.g.dart';

/// Local wall clock used by the shell screens; overridable in tests/E2E
/// journeys.
@Riverpod(keepAlive: true)
DateTime Function() appClock(Ref ref) => DateTime.now;
