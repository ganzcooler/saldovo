import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/errors/error_messages.dart';
import 'package:saldovo/core/l10n/l10n.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('de'));
  });

  test('maps every typed failure to its central German message', () {
    expect(
      appErrorMessage(const ValidationFailure(field: 'name'), l10n),
      l10n.errorValidation,
    );
    expect(
      appErrorMessage(const NotFoundFailure(resource: 'account'), l10n),
      l10n.errorNotFound,
    );
    expect(appErrorMessage(const CryptoFailure(), l10n), l10n.errorCrypto);
    expect(appErrorMessage(const ImportFailure(), l10n), l10n.errorImport);
    expect(appErrorMessage(const StorageFailure(), l10n), l10n.errorStorage);
    expect(
      appErrorMessage(
        const StorageFailure(kind: StorageFailureKind.full),
        l10n,
      ),
      l10n.errorStorageFull,
    );
    expect(
      appErrorMessage(
        const StorageFailure(kind: StorageFailureKind.corrupt),
        l10n,
      ),
      l10n.errorStorageCorrupt,
    );
    expect(
      appErrorMessage(
        const StorageFailure(kind: StorageFailureKind.read),
        l10n,
      ),
      l10n.errorStorageRead,
    );
    expect(l10n.errorStorageFull, contains('Speicher voll'));
  });

  test('unexpected errors get the generic message without raw details', () {
    final Object error = Exception('Konto Girokonto 12.345,67 €');
    final String message = appErrorMessage(error, l10n);
    expect(message, l10n.errorUnexpected);
    expect(message, isNot(contains('Girokonto')));
    expect(message, isNot(contains('12.345')));
    expect(message, isNot(contains('Exception')));
  });

  test('typed failures implement Exception and are sealed', () {
    expect(const ValidationFailure(), isA<Exception>());
    expect(const StorageFailure(), isA<AppFailure>());
  });
}
