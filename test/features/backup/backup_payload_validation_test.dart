import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/backup/domain/backup_payload_validation.dart';
import 'package:saldovo/features/backup/domain/backup_snapshot.dart';

import '../../helpers/backup_fakes.dart';

Map<String, Object?> _validPayload() {
  return buildBackupPayload(
    metadata: sampleBackupMetadata(),
    snapshot: sampleBackupSnapshot(),
  );
}

Map<String, Object?> _withTransaction(
  Map<String, Object?> payload,
  Map<String, Object?> Function(Map<String, Object?>) edit,
) {
  final Map<String, Object?> copy =
      jsonDecode(jsonEncode(payload)) as Map<String, Object?>;
  final Map<String, Object?> data = copy['data']! as Map<String, Object?>;
  final List<Object?> rows = data['transactions']! as List<Object?>;
  rows[0] = edit(Map<String, Object?>.from(rows[0]! as Map<String, Object?>));
  return copy;
}

void main() {
  test('valid payload normalizes counts and required fields', () {
    final ValidatedBackupPayload result = validateBackupPayload(
      _validPayload(),
      currentSchemaVersion: 1,
    );
    expect(result.counts['accounts'], 1);
    expect(result.counts['categories'], 1);
    expect(result.counts['transactions'], 1);
    expect(result.counts['budgets'], 0);
    expect(result.tables['transactions'], hasLength(1));
  });

  test('counts mismatch and duplicate UUIDs are rejected', () {
    final Map<String, Object?> badCounts = _validPayload();
    (badCounts['counts']! as Map<String, Object?>)['accounts'] = 2;
    expect(
      () => validateBackupPayload(badCounts),
      throwsA(
        isA<CryptoFailure>().having(
          (CryptoFailure e) => e.kind,
          'kind',
          CryptoFailureKind.corrupt,
        ),
      ),
    );

    final Map<String, Object?> duplicateId =
        jsonDecode(jsonEncode(_validPayload())) as Map<String, Object?>;
    final Map<String, Object?> data =
        duplicateId['data']! as Map<String, Object?>;
    final List<Object?> categories = data['categories']! as List<Object?>;
    final Map<String, Object?> category =
        categories[0]! as Map<String, Object?>;
    category['id'] = '01900000-0000-7000-8000-000000000001';
    expect(
      () => validateBackupPayload(duplicateId),
      throwsA(isA<CryptoFailure>()),
    );
  });

  test('missing references, invalid UUIDs and invalid field types are '
      'rejected while unknown fields are ignored', () {
    final Map<String, Object?> missingRef = _withTransaction(
      _validPayload(),
      (Map<String, Object?> row) =>
          row..['account_id'] = '01900000-0000-7000-8000-999999999999',
    );
    expect(
      () => validateBackupPayload(missingRef),
      throwsA(isA<CryptoFailure>()),
    );

    final Map<String, Object?> badUuid = _withTransaction(
      _validPayload(),
      (Map<String, Object?> row) => row..['id'] = 'not-a-uuid',
    );
    expect(() => validateBackupPayload(badUuid), throwsA(isA<CryptoFailure>()));

    final Map<String, Object?> badType = _withTransaction(
      _validPayload(),
      (Map<String, Object?> row) => row..['amount_cents'] = '10.00',
    );
    expect(() => validateBackupPayload(badType), throwsA(isA<CryptoFailure>()));

    final Map<String, Object?> unknownField = _withTransaction(
      _validPayload(),
      (Map<String, Object?> row) => row..['future_field'] = <String, Object?>{},
    );
    final ValidatedBackupPayload validated = validateBackupPayload(
      unknownField,
    );
    expect(
      validated.tables['transactions']!.single.keys,
      isNot(contains('future_field')),
    );
  });

  test('invalid IBAN checksum and inconsistent name_key are rejected', () {
    final Map<String, Object?> badIban =
        jsonDecode(jsonEncode(_validPayload())) as Map<String, Object?>;
    final Map<String, Object?> data = badIban['data']! as Map<String, Object?>;
    final Map<String, Object?> account =
        (data['accounts']! as List<Object?>).single! as Map<String, Object?>;
    account['iban'] = 'DE89370400440532013001';
    expect(() => validateBackupPayload(badIban), throwsA(isA<CryptoFailure>()));

    final Map<String, Object?> badNameKey =
        jsonDecode(jsonEncode(_validPayload())) as Map<String, Object?>;
    final Map<String, Object?> data2 =
        badNameKey['data']! as Map<String, Object?>;
    final Map<String, Object?> account2 =
        (data2['accounts']! as List<Object?>).single! as Map<String, Object?>;
    account2['name_key'] = 'stale-key';
    expect(
      () => validateBackupPayload(badNameKey),
      throwsA(isA<CryptoFailure>()),
    );
  });
}
