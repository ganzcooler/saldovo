import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/errors/storage_guard.dart';

void main() {
  test('guardStorage maps Exceptions to StorageFailure', () async {
    await expectLater(
      guardStorage<void>(() async => throw const FormatException('bad')),
      throwsA(isA<StorageFailure>()),
    );
  });

  test('guardStorage lets programming Errors propagate', () async {
    await expectLater(
      guardStorage<void>(() async => throw StateError('bug')),
      throwsA(isA<StateError>()),
    );
  });
}
