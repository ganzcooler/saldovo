import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/backup/domain/backup_crypto.dart';
import 'package:saldovo/features/backup/domain/backup_format.dart';

import '../../helpers/backup_fakes.dart';

Uint8List _hex(String value) {
  final String cleaned = value.replaceAll(RegExp(r'\s+'), '');
  return Uint8List.fromList(<int>[
    for (int i = 0; i < cleaned.length; i += 2)
      int.parse(cleaned.substring(i, i + 2), radix: 16),
  ]);
}

final Uint8List _fixedSalt = Uint8List.fromList(
  List<int>.generate(16, (int i) => i + 1),
);
final Uint8List _fixedNonce = Uint8List.fromList(
  List<int>.generate(12, (int i) => i + 20),
);

void main() {
  test('Argon2id matches the RFC 9106 test vector', () async {
    const DartArgon2id algorithm = DartArgon2id(
      parallelism: 4,
      memory: 32,
      iterations: 3,
      hashLength: 32,
      maxIsolates: 0,
    );
    final SecretKey key = await algorithm.deriveKey(
      secretKey: SecretKey(List<int>.filled(32, 1)),
      nonce: List<int>.filled(16, 2),
      optionalSecret: List<int>.filled(8, 3),
      associatedData: List<int>.filled(12, 4),
    );
    expect(
      await key.extractBytes(),
      _hex(
        '0d 64 0d f5 8d 78 76 6c 08 c0 37 a3 4a 8b 53 c9 '
        'd0 1e f0 45 2d 75 b6 5e b5 25 20 e9 6b 01 e6 59',
      ),
    );
  });

  test('AES-256-GCM matches the NIST vector and rejects tampering', () async {
    final Uint8List key = _hex(
      'feffe9928665731c6d6a8f9467308308'
      'feffe9928665731c6d6a8f9467308308',
    );
    final Uint8List nonce = _hex('cafebabefacedbaddecaf888');
    final Uint8List plaintext = _hex(
      'd9313225f88406e5a55909c5aff5269a'
      '86a7a9531534f7da2e4c303d8a318a72'
      '1c3c0c95956809532fcf0e2449a6b525'
      'b16aedf5aa0de657ba637b39',
    );
    final Uint8List aad = _hex('feedfacedeadbeeffeedfacedeadbeefabaddad2');
    final AesGcmResult result = await encryptBackupAesGcm(
      plaintext: plaintext,
      keyBytes: key,
      nonce: nonce,
      aad: aad,
    );
    expect(
      result.ciphertext,
      _hex(
        '522dc1f099567d07f47f37a32a84427d'
        '643a8cdcbfe5c0c97598a2bd2555d1aa'
        '8cb08e48590dbb3da7b08b1056828838'
        'c5f61e6393ba7a0abcc9f662',
      ),
    );
    expect(result.mac, _hex('76fc6ece0f4e1768cddf8853bb2d551b'));

    final Uint8List decrypted = await decryptBackupAesGcm(
      ciphertext: result.ciphertext,
      mac: result.mac,
      keyBytes: key,
      nonce: nonce,
      aad: aad,
    );
    expect(decrypted, plaintext);

    final Uint8List changedCiphertext = Uint8List.fromList(result.ciphertext)
      ..[0] ^= 0x01;
    await expectLater(
      decryptBackupAesGcm(
        ciphertext: changedCiphertext,
        mac: result.mac,
        keyBytes: key,
        nonce: nonce,
        aad: aad,
      ),
      throwsA(
        isA<CryptoFailure>().having(
          (CryptoFailure e) => e.kind,
          'kind',
          CryptoFailureKind.wrongPassphrase,
        ),
      ),
    );
    await expectLater(
      decryptBackupAesGcm(
        ciphertext: result.ciphertext,
        mac: result.mac,
        keyBytes: key,
        nonce: nonce,
        aad: Uint8List.fromList(<int>[...aad, 0]),
      ),
      throwsA(
        isA<CryptoFailure>().having(
          (CryptoFailure e) => e.kind,
          'kind',
          CryptoFailureKind.wrongPassphrase,
        ),
      ),
    );
  });

  test('empty AES-256-GCM vector matches the known tag', () async {
    final AesGcmResult result = await encryptBackupAesGcm(
      plaintext: Uint8List(0),
      keyBytes: Uint8List(32),
      nonce: Uint8List(12),
      aad: Uint8List(0),
    );
    expect(result.mac, _hex('530f8afbc74536b9a963b4f1c4cb738b'));
  });

  test('AES-256-GCM pre-validates key, nonce and MAC sizes', () async {
    final Uint8List key = Uint8List(32);
    final Uint8List nonce = Uint8List(12);
    final Uint8List plaintext = Uint8List.fromList(<int>[1, 2, 3]);
    final Uint8List aad = Uint8List(0);

    Future<void> expectInvalidParameters(Future<Object?> future) async {
      await expectLater(
        future,
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.invalidParameters,
          ),
        ),
      );
    }

    await expectInvalidParameters(
      encryptBackupAesGcm(
        plaintext: plaintext,
        keyBytes: Uint8List(31),
        nonce: nonce,
        aad: aad,
      ),
    );
    await expectInvalidParameters(
      encryptBackupAesGcm(
        plaintext: plaintext,
        keyBytes: key,
        nonce: Uint8List(11),
        aad: aad,
      ),
    );

    final AesGcmResult valid = await encryptBackupAesGcm(
      plaintext: plaintext,
      keyBytes: key,
      nonce: nonce,
      aad: aad,
    );
    final Uint8List decrypted = await decryptBackupAesGcm(
      ciphertext: valid.ciphertext,
      mac: valid.mac,
      keyBytes: key,
      nonce: nonce,
      aad: aad,
    );
    expect(decrypted, plaintext);

    await expectInvalidParameters(
      decryptBackupAesGcm(
        ciphertext: valid.ciphertext,
        mac: Uint8List(15),
        keyBytes: key,
        nonce: nonce,
        aad: aad,
      ),
    );
    await expectInvalidParameters(
      decryptBackupAesGcm(
        ciphertext: valid.ciphertext,
        mac: valid.mac,
        keyBytes: Uint8List(31),
        nonce: nonce,
        aad: aad,
      ),
    );
  });

  test('NFC-normalized passphrases derive the same key', () async {
    final BackupKdfParameters parameters = BackupKdfProfile.minimum.parameters(
      salt: _fixedSalt,
    );
    const String composed = 'Überlegung12'; // U+00DC
    const String decomposed = 'U\u0308berlegung12'; // U + combining diaeresis
    final Uint8List keyA = await deriveBackupKeyBytes(
      passphrase: composed,
      salt: _fixedSalt,
      parameters: parameters,
    );
    final Uint8List keyB = await deriveBackupKeyBytes(
      passphrase: decomposed,
      salt: _fixedSalt,
      parameters: parameters,
    );
    expect(keyA, keyB);
    expect(keyA, hasLength(32));
  });

  test(
    'container round-trip writes the exact header, AAD and payload format',
    () async {
      final DateTime at = DateTime.utc(2026, 12, 22, 20, 15);
      final EncryptedBackup encrypted = await encryptBackupFile(
        snapshot: sampleBackupSnapshot(),
        metadata: sampleBackupMetadata(),
        passphrase: 'correct horse battery staple',
        profile: BackupKdfProfile.minimum,
        salt: _fixedSalt,
        nonce: _fixedNonce,
      );
      expect(encrypted.fileName, 'saldovo-backup-20261222-201500.saldovo');
      expect(encrypted.header.createdAt, at);
      expect(encrypted.header.appVersion, '1.0.0');
      expect(encrypted.header.buildNumber, 1);
      expect(encrypted.header.platform, 'android');
      expect(encrypted.header.schemaVersion, 1);
      expect(encrypted.header.kdf.profileLabel, 'minimum');
      expect(encrypted.header.kdf.salt, _fixedSalt);
      expect(encrypted.header.nonce, _fixedNonce);
      expect(encrypted.header.mac, hasLength(16));

      final String expectedAad = <String>[
        'saldovo-backup-v1',
        'formatVersion=1',
        'createdAt=2026-12-22T20:15:00.000Z',
        'appVersion=1.0.0',
        'buildNumber=1',
        'platform=android',
        'schemaVersion=1',
        'kdf=argon2id;version=19;memoryKiB=19456;iterations=2;parallelism=1;'
            'salt=${base64.encode(_fixedSalt)}',
        'cipher=AES-256-GCM;nonce=${base64.encode(_fixedNonce)};tagLength=16',
        'payload=json;compression=deflate;encoding=utf-8',
      ].join('\n');
      expect(encrypted.header.canonicalAad(), expectedAad);
      expect(expectedAad.endsWith('\n'), isFalse);

      final Map<String, Object?> container =
          jsonDecode(utf8.decode(encrypted.bytes)) as Map<String, Object?>;
      expect(container['magic'], 'SALDOVO-BACKUP');
      expect(container['formatVersion'], 1);
      expect(container['createdAt'], '2026-12-22T20:15:00.000Z');
      expect(container['schemaVersion'], 1);
      final Map<String, Object?> app =
          container['app']! as Map<String, Object?>;
      expect(app, <String, Object?>{
        'version': '1.0.0',
        'buildNumber': 1,
        'platform': 'android',
      });
      final Map<String, Object?> cipher =
          container['cipher']! as Map<String, Object?>;
      expect(cipher['algorithm'], 'AES-256-GCM');
      expect(cipher['nonce'], base64.encode(_fixedNonce));
      expect(cipher['tagLength'], 16);
      final Map<String, Object?> payload =
          container['payload']! as Map<String, Object?>;
      expect(payload['encoding'], 'json');
      expect(payload['compression'], 'deflate');
      expect(payload['ciphertext'], isA<String>());
      expect(base64.decode(container['mac']! as String), hasLength(16));

      final DecodedBackupFile decoded = await decryptBackupFile(
        bytes: encrypted.bytes,
        passphrase: 'correct horse battery staple',
      );
      expect(decoded.header.schemaVersion, 1);
      expect(decoded.payload['format'], 'saldovo-data');
      expect(decoded.payload['formatVersion'], 1);
      expect(decoded.payload['schemaVersion'], 1);
      expect(decoded.payload['exportedAt'], '2026-12-22T20:15:00.000Z');
      final Map<String, Object?> counts =
          decoded.payload['counts']! as Map<String, Object?>;
      expect(counts['accounts'], 1);
      expect(counts['categories'], 1);
      expect(counts['transactions'], 1);
      expect(counts['budgets'], 0);
      expect(counts['userPreferences'], 0);
      final Map<String, Object?> data =
          decoded.payload['data']! as Map<String, Object?>;
      expect(
        (data['transactions']! as List<Object?>).single,
        isNot(contains('row_id')),
      );
      final Map<String, Object?> transaction =
          (data['transactions']! as List<Object?>).single!
              as Map<String, Object?>;
      expect(transaction['title'], 'Wocheneinkauf');
    },
  );

  test('microsecond timestamps from the real clock export canonical '
      'milliseconds and decrypt', () async {
    final DateTime now = DateTime.utc(2026, 12, 25, 9, 52, 55, 847, 362);
    final EncryptedBackup encrypted = await encryptBackupFile(
      snapshot: sampleBackupSnapshot(),
      metadata: sampleBackupMetadata(at: now),
      passphrase: 'correct horse battery staple',
      profile: BackupKdfProfile.minimum,
      salt: _fixedSalt,
      nonce: _fixedNonce,
    );
    expect(
      encrypted.header.createdAt,
      DateTime.utc(2026, 12, 25, 9, 52, 55, 847),
    );
    expect(encrypted.fileName, 'saldovo-backup-20261225-095255.saldovo');
    final Map<String, Object?> container =
        jsonDecode(utf8.decode(encrypted.bytes)) as Map<String, Object?>;
    expect(container['createdAt'], '2026-12-25T09:52:55.847Z');
    final DecodedBackupFile decoded = await decryptBackupFile(
      bytes: encrypted.bytes,
      passphrase: 'correct horse battery staple',
    );
    expect(decoded.payload['exportedAt'], '2026-12-25T09:52:55.847Z');
  });

  test('wrong passphrase and header/AAD/nonce/ciphertext tampering fail '
      'with the generic wrong-passphrase error', () async {
    final EncryptedBackup encrypted = await encryptBackupFile(
      snapshot: sampleBackupSnapshot(),
      metadata: sampleBackupMetadata(),
      passphrase: 'correct horse battery staple',
      profile: BackupKdfProfile.minimum,
      salt: _fixedSalt,
      nonce: _fixedNonce,
    );

    Future<void> expectGenericFailure(
      Uint8List bytes,
      String passphrase,
    ) async {
      await expectLater(
        decryptBackupFile(bytes: bytes, passphrase: passphrase),
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.wrongPassphrase,
          ),
        ),
      );
    }

    await expectGenericFailure(encrypted.bytes, 'wrong horse battery staple');

    Map<String, dynamic> parse() =>
        jsonDecode(utf8.decode(encrypted.bytes)) as Map<String, dynamic>;

    // Header timestamp change (valid format, invalid AAD).
    final Map<String, dynamic> changedTimestamp = parse();
    changedTimestamp['createdAt'] = '2026-12-22T20:15:01.000Z';
    await expectGenericFailure(
      Uint8List.fromList(utf8.encode(jsonEncode(changedTimestamp))),
      'correct horse battery staple',
    );

    // App metadata/AAD change.
    final Map<String, dynamic> changedVersion = parse();
    (changedVersion['app']! as Map<String, dynamic>)['version'] = '1.0.1';
    await expectGenericFailure(
      Uint8List.fromList(utf8.encode(jsonEncode(changedVersion))),
      'correct horse battery staple',
    );

    // KDF salt change re-derives another key.
    final Map<String, dynamic> changedSalt = parse();
    (changedSalt['kdf']! as Map<String, dynamic>)['salt'] = base64.encode(
      List<int>.generate(16, (int i) => i + 100),
    );
    await expectGenericFailure(
      Uint8List.fromList(utf8.encode(jsonEncode(changedSalt))),
      'correct horse battery staple',
    );

    // Nonce change.
    final Map<String, dynamic> changedNonce = parse();
    (changedNonce['cipher']! as Map<String, dynamic>)['nonce'] = base64.encode(
      List<int>.generate(12, (int i) => i + 100),
    );
    await expectGenericFailure(
      Uint8List.fromList(utf8.encode(jsonEncode(changedNonce))),
      'correct horse battery staple',
    );

    // Ciphertext change.
    final Map<String, dynamic> changedCiphertext = parse();
    final String ciphertext =
        (changedCiphertext['payload']! as Map<String, dynamic>)['ciphertext']
            as String;
    final List<int> ciphertextBytes = base64.decode(ciphertext);
    ciphertextBytes[0] ^= 0x01;
    (changedCiphertext['payload']! as Map<String, dynamic>)['ciphertext'] =
        base64.encode(ciphertextBytes);
    await expectGenericFailure(
      Uint8List.fromList(utf8.encode(jsonEncode(changedCiphertext))),
      'correct horse battery staple',
    );

    // MAC change.
    final Map<String, dynamic> changedMac = parse();
    final List<int> macBytes = base64.decode(changedMac['mac']! as String);
    macBytes[0] ^= 0x01;
    changedMac['mac'] = base64.encode(macBytes);
    await expectGenericFailure(
      Uint8List.fromList(utf8.encode(jsonEncode(changedMac))),
      'correct horse battery staple',
    );
  });

  test(
    'truncated, unknown format and unknown algorithms are rejected',
    () async {
      final EncryptedBackup encrypted = await encryptBackupFile(
        snapshot: sampleBackupSnapshot(),
        metadata: sampleBackupMetadata(),
        passphrase: 'correct horse battery staple',
        profile: BackupKdfProfile.minimum,
        salt: _fixedSalt,
        nonce: _fixedNonce,
      );
      await expectLater(
        decryptBackupFile(
          bytes: Uint8List.sublistView(encrypted.bytes, 0, 20),
          passphrase: 'correct horse battery staple',
        ),
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.corrupt,
          ),
        ),
      );

      Map<String, dynamic> parse() =>
          jsonDecode(utf8.decode(encrypted.bytes)) as Map<String, dynamic>;

      Future<void> expectUnsupported(Map<String, dynamic> map) async {
        await expectLater(
          decryptBackupFile(
            bytes: Uint8List.fromList(utf8.encode(jsonEncode(map))),
            passphrase: 'correct horse battery staple',
          ),
          throwsA(
            isA<CryptoFailure>().having(
              (CryptoFailure e) => e.kind,
              'kind',
              CryptoFailureKind.unsupported,
            ),
          ),
        );
      }

      final Map<String, dynamic> wrongMagic = parse();
      wrongMagic['magic'] = 'OTHER-BACKUP';
      await expectUnsupported(wrongMagic);

      final Map<String, dynamic> wrongKdf = parse();
      (wrongKdf['kdf']! as Map<String, dynamic>)['algorithm'] = 'scrypt';
      await expectUnsupported(wrongKdf);

      final Map<String, dynamic> wrongCipher = parse();
      (wrongCipher['cipher']! as Map<String, dynamic>)['algorithm'] =
          'AES-256-CBC';
      await expectUnsupported(wrongCipher);

      final Map<String, dynamic> wrongEncoding = parse();
      (wrongEncoding['payload']! as Map<String, dynamic>)['encoding'] = 'xml';
      await expectUnsupported(wrongEncoding);
    },
  );

  test('KDF parameter limits are enforced before derivation', () async {
    final EncryptedBackup encrypted = await encryptBackupFile(
      snapshot: sampleBackupSnapshot(),
      metadata: sampleBackupMetadata(),
      passphrase: 'correct horse battery staple',
      profile: BackupKdfProfile.minimum,
      salt: _fixedSalt,
      nonce: _fixedNonce,
    );
    Map<String, dynamic> parse() =>
        jsonDecode(utf8.decode(encrypted.bytes)) as Map<String, dynamic>;

    final List<Map<String, Object?>> invalidParameters = <Map<String, Object?>>[
      <String, Object?>{'memoryKiB': 19455},
      <String, Object?>{'memoryKiB': 131073},
      <String, Object?>{'iterations': 0},
      <String, Object?>{'iterations': 11},
      <String, Object?>{'parallelism': 0},
      <String, Object?>{'parallelism': 5},
    ];
    for (final Map<String, Object?> change in invalidParameters) {
      final Map<String, dynamic> map = parse();
      (map['kdf']! as Map<String, dynamic>).addAll(change);
      await expectLater(
        decryptBackupFile(
          bytes: Uint8List.fromList(utf8.encode(jsonEncode(map))),
          passphrase: 'correct horse battery staple',
        ),
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.invalidParameters,
          ),
        ),
        reason: '$change',
      );
    }

    for (final int saltLength in <int>[15, 65]) {
      final Map<String, dynamic> map = parse();
      (map['kdf']! as Map<String, dynamic>)['salt'] = base64.encode(
        List<int>.generate(saltLength, (int i) => i),
      );
      await expectLater(
        decryptBackupFile(
          bytes: Uint8List.fromList(utf8.encode(jsonEncode(map))),
          passphrase: 'correct horse battery staple',
        ),
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.invalidParameters,
          ),
        ),
        reason: 'salt length $saltLength',
      );
    }

    for (final Map<String, Object?> change in <Map<String, Object?>>[
      <String, Object?>{'nonce': base64.encode(List<int>.filled(11, 1))},
      <String, Object?>{'tagLength': 12},
    ]) {
      final Map<String, dynamic> map = parse();
      (map['cipher']! as Map<String, dynamic>).addAll(change);
      await expectLater(
        decryptBackupFile(
          bytes: Uint8List.fromList(utf8.encode(jsonEncode(map))),
          passphrase: 'correct horse battery staple',
        ),
        throwsA(
          isA<CryptoFailure>().having(
            (CryptoFailure e) => e.kind,
            'kind',
            CryptoFailureKind.invalidParameters,
          ),
        ),
        reason: '$change',
      );
    }
    expect(BackupKdfProfile.supportedProfiles, hasLength(3));
  });

  test('decompression bomb and file size limits are enforced', () async {
    final Uint8List bomb = deflateBackupPayload(
      Uint8List.fromList(List<int>.filled(1024 * 1024, 0)),
    );
    await expectLater(
      Future<void>.sync(
        () => inflateBackupPayloadBounded(bomb, maxBytes: 1024),
      ),
      throwsA(
        isA<CryptoFailure>().having(
          (CryptoFailure e) => e.kind,
          'kind',
          CryptoFailureKind.fileTooLarge,
        ),
      ),
    );

    final EncryptedBackup encrypted = await encryptBackupFile(
      snapshot: sampleBackupSnapshot(),
      metadata: sampleBackupMetadata(),
      passphrase: 'correct horse battery staple',
      profile: BackupKdfProfile.minimum,
      salt: _fixedSalt,
      nonce: _fixedNonce,
    );
    await expectLater(
      decryptBackupFile(
        bytes: encrypted.bytes,
        passphrase: 'correct horse battery staple',
        limits: const BackupLimits(maxBackupFileBytes: 16),
      ),
      throwsA(
        isA<CryptoFailure>().having(
          (CryptoFailure e) => e.kind,
          'kind',
          CryptoFailureKind.fileTooLarge,
        ),
      ),
    );
    await expectLater(
      decryptBackupFile(
        bytes: encrypted.bytes,
        passphrase: 'correct horse battery staple',
        limits: const BackupLimits(maxPayloadBytes: 32),
      ),
      throwsA(
        isA<CryptoFailure>().having(
          (CryptoFailure e) => e.kind,
          'kind',
          CryptoFailureKind.fileTooLarge,
        ),
      ),
    );
  });

  test(
    'newer formats/schemas are rejected and older schemas migrate',
    () async {
      final EncryptedBackup encrypted = await encryptBackupFile(
        snapshot: sampleBackupSnapshot(),
        metadata: sampleBackupMetadata(),
        passphrase: 'correct horse battery staple',
        profile: BackupKdfProfile.minimum,
        salt: _fixedSalt,
        nonce: _fixedNonce,
      );
      Map<String, dynamic> parse() =>
          jsonDecode(utf8.decode(encrypted.bytes)) as Map<String, dynamic>;

      Future<void> expectVersionFailure(Map<String, dynamic> map) async {
        await expectLater(
          decryptBackupFile(
            bytes: Uint8List.fromList(utf8.encode(jsonEncode(map))),
            passphrase: 'correct horse battery staple',
          ),
          throwsA(
            isA<CryptoFailure>().having(
              (CryptoFailure e) => e.kind,
              'kind',
              CryptoFailureKind.unsupportedVersion,
            ),
          ),
        );
      }

      final Map<String, dynamic> newerFormat = parse();
      newerFormat['formatVersion'] = 2;
      await expectVersionFailure(newerFormat);

      final Map<String, dynamic> newerSchema = parse();
      newerSchema['schemaVersion'] = 2;
      await expectVersionFailure(newerSchema);

      // Unknown fields at the same schema version are ignored.
      final Map<String, dynamic> unknownFields = parse();
      unknownFields['futureField'] = <String, Object?>{'ignored': true};
      final DecodedBackupFile decoded = await decryptBackupFile(
        bytes: Uint8List.fromList(utf8.encode(jsonEncode(unknownFields))),
        passphrase: 'correct horse battery staple',
      );
      expect(decoded.payload['schemaVersion'], 1);

      // An older schema is accepted when the app supports a newer one and is
      // migrated logically (identity allowed when fields are unchanged).
      final DecodedBackupFile migrated = await decryptBackupFile(
        bytes: encrypted.bytes,
        passphrase: 'correct horse battery staple',
        currentSchemaVersion: 2,
        migrations: <int, BackupPayloadMigration>{
          1: (Map<String, Object?> payload) =>
              Map<String, Object?>.from(payload),
        },
      );
      expect(migrated.header.schemaVersion, 1);
      expect(migrated.payload['schemaVersion'], 2);
      expect(
        (migrated.payload['counts']! as Map<String, Object?>)['accounts'],
        1,
      );
    },
  );

  test('all supported KDF profiles remain readable', () async {
    expect(BackupKdfProfile.defaultProfile.memoryKiB, 65536);
    expect(BackupKdfProfile.defaultProfile.iterations, 3);
    expect(BackupKdfProfile.defaultProfile.parallelism, 1);
    expect(BackupKdfProfile.lowEnd.memoryKiB, 32768);
    expect(BackupKdfProfile.minimum.memoryKiB, 19456);
    for (final BackupKdfProfile profile in BackupKdfProfile.supportedProfiles) {
      final EncryptedBackup encrypted = await encryptBackupFile(
        snapshot: sampleBackupSnapshot(),
        metadata: sampleBackupMetadata(),
        passphrase: 'correct horse battery staple',
        profile: profile,
        salt: _fixedSalt,
        nonce: _fixedNonce,
      );
      expect(encrypted.header.kdf.profileLabel, profile.label);
      expect(encrypted.header.kdf.version, 19);
      expect(encrypted.header.cipherAlgorithm, 'AES-256-GCM');
      expect(encrypted.header.tagLength, 16);
      final DecodedBackupFile decoded = await decryptBackupFile(
        bytes: encrypted.bytes,
        passphrase: 'correct horse battery staple',
      );
      expect(
        (decoded.payload['counts']! as Map<String, Object?>)['accounts'],
        1,
      );
    }
  });
}
