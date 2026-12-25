import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

import '../../../core/errors/app_failure.dart';
import 'backup_format.dart';
import 'backup_snapshot.dart';
import 'backup_text.dart';

typedef BackupPayloadMigration = Map<String, Object?> Function(
  Map<String, Object?> payload,
);

class EncryptedBackup {
  const EncryptedBackup({
    required this.bytes,
    required this.header,
    required this.fileName,
  });

  final Uint8List bytes;
  final BackupHeader header;
  final String fileName;
}

class DecodedBackupFile {
  const DecodedBackupFile({required this.header, required this.payload});

  final BackupHeader header;
  final Map<String, Object?> payload;
}

class AesGcmResult {
  const AesGcmResult({required this.ciphertext, required this.mac});

  final Uint8List ciphertext;
  final Uint8List mac;
}

Uint8List secureRandomBytes(int length, {Random? random}) {
  final Random source = random ?? Random.secure();
  final Uint8List bytes = Uint8List(length);
  for (int i = 0; i < length; i++) {
    bytes[i] = source.nextInt(256);
  }
  return bytes;
}

/// Derives the 32-byte backup key with pure-Dart Argon2id.
///
/// The Argon2id implementation releases its memory before returning, so the
/// memory peak of key derivation does not overlap with JSON/deflate work.
Future<Uint8List> deriveBackupKeyBytes({
  required String passphrase,
  required Uint8List salt,
  required BackupKdfParameters parameters,
}) async {
  parameters.validateForDecrypt();
  final String normalized = normalizeBackupPassphrase(passphrase);
  final Uint8List passwordBytes = Uint8List.fromList(utf8.encode(normalized));
  try {
    final DartArgon2id algorithm = DartArgon2id(
      parallelism: parameters.parallelism,
      memory: parameters.memoryKiB,
      iterations: parameters.iterations,
      hashLength: BackupFormat.kdfOutputBytes,
      maxIsolates: 0,
    );
    final DartArgon2State state = algorithm.newState();
    try {
      final List<int> derived = await state.deriveKeyBytes(
        password: passwordBytes,
        nonce: salt,
      );
      final Uint8List result = Uint8List.fromList(derived);
      if (result.length != BackupFormat.kdfOutputBytes) {
        throw const CryptoFailure();
      }
      return result;
    } finally {
      state.tryReleaseMemory();
    }
  } finally {
    passwordBytes.fillRange(0, passwordBytes.length, 0);
  }
}

Future<AesGcmResult> encryptBackupAesGcm({
  required Uint8List plaintext,
  required Uint8List keyBytes,
  required Uint8List nonce,
  required Uint8List aad,
}) async {
  if (keyBytes.length != BackupFormat.kdfOutputBytes ||
      nonce.length != BackupFormat.nonceBytes) {
    throw const CryptoFailure(kind: CryptoFailureKind.invalidParameters);
  }
  final SecretKeyData key = SecretKeyData(
    Uint8List.fromList(keyBytes),
    overwriteWhenDestroyed: true,
  );
  try {
    final SecretBox box = await DartAesGcm.with256bits().encrypt(
      plaintext,
      secretKey: key,
      nonce: nonce,
      aad: aad,
    );
    return AesGcmResult(
      ciphertext: Uint8List.fromList(box.cipherText),
      mac: Uint8List.fromList(box.mac.bytes),
    );
  } on ArgumentError {
    throw const CryptoFailure(kind: CryptoFailureKind.invalidParameters);
  } finally {
    key.destroy();
  }
}

Future<Uint8List> decryptBackupAesGcm({
  required Uint8List ciphertext,
  required Uint8List mac,
  required Uint8List keyBytes,
  required Uint8List nonce,
  required Uint8List aad,
}) async {
  if (keyBytes.length != BackupFormat.kdfOutputBytes ||
      nonce.length != BackupFormat.nonceBytes ||
      mac.length != BackupFormat.tagLength) {
    throw const CryptoFailure(kind: CryptoFailureKind.invalidParameters);
  }
  final SecretKeyData key = SecretKeyData(
    Uint8List.fromList(keyBytes),
    overwriteWhenDestroyed: true,
  );
  try {
    final List<int> clear = await DartAesGcm.with256bits().decrypt(
      SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
      secretKey: key,
      aad: aad,
    );
    return Uint8List.fromList(clear);
  } on SecretBoxAuthenticationError {
    throw const CryptoFailure(kind: CryptoFailureKind.wrongPassphrase);
  } on ArgumentError {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  } finally {
    key.destroy();
  }
}

/// DEFLATE in the ZLIB container (RFC 1950), level 6, before encryption.
Uint8List deflateBackupPayload(Uint8List plaintext) {
  return Uint8List.fromList(ZLibCodec(level: 6).encode(plaintext));
}

class _OutputLimitExceeded implements Exception {
  const _OutputLimitExceeded();
}

class _LimitedBytesSink implements Sink<List<int>> {
  _LimitedBytesSink(this.maxBytes);

  final int maxBytes;
  final BytesBuilder _builder = BytesBuilder(copy: false);
  int _total = 0;

  @override
  void add(List<int> chunk) {
    _total += chunk.length;
    if (_total > maxBytes) {
      throw const _OutputLimitExceeded();
    }
    _builder.add(chunk);
  }

  @override
  void close() {}

  Uint8List takeBytes() => _builder.takeBytes();
}

/// Inflates a ZLIB payload while enforcing the decompressed size cap before
/// the output is materialized in full.
Uint8List inflateBackupPayloadBounded(
  Uint8List compressed, {
  required int maxBytes,
}) {
  final _LimitedBytesSink sink = _LimitedBytesSink(maxBytes);
  try {
    final ByteConversionSink input = ZLibCodec(level: 6).decoder
        .startChunkedConversion(sink);
    const int chunkSize = 64 * 1024;
    for (int start = 0; start < compressed.length; start += chunkSize) {
      final int end = start + chunkSize < compressed.length
          ? start + chunkSize
          : compressed.length;
      input.add(Uint8List.sublistView(compressed, start, end));
    }
    input.close();
    return sink.takeBytes();
  } on _OutputLimitExceeded {
    throw const CryptoFailure(kind: CryptoFailureKind.fileTooLarge);
  } on CryptoFailure {
    rethrow;
  } on Object {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
}

Future<EncryptedBackup> encryptBackupFile({
  required BackupSnapshot snapshot,
  required BackupMetadata metadata,
  required String passphrase,
  BackupKdfProfile profile = BackupKdfProfile.defaultProfile,
  Uint8List? salt,
  Uint8List? nonce,
  BackupLimits limits = const BackupLimits(),
  Random? random,
}) async {
  metadata.validateForExport();
  if (metadata.schemaVersion > BackupFormat.schemaVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupportedVersion);
  }

  final Uint8List saltBytes =
      salt ?? secureRandomBytes(BackupFormat.saltBytes, random: random);
  if (saltBytes.length != BackupFormat.saltBytes) {
    throw const CryptoFailure(kind: CryptoFailureKind.invalidParameters);
  }
  final BackupKdfParameters parameters = profile.parameters(salt: saltBytes);
  parameters.validateForDecrypt();

  // Derive the key first; Argon2id memory is released before JSON/deflate.
  final Uint8List keyBytes = await deriveBackupKeyBytes(
    passphrase: passphrase,
    salt: saltBytes,
    parameters: parameters,
  );
  try {
    final Uint8List nonceBytes =
        nonce ?? secureRandomBytes(BackupFormat.nonceBytes, random: random);
    if (nonceBytes.length != BackupFormat.nonceBytes) {
      throw const CryptoFailure(kind: CryptoFailureKind.invalidParameters);
    }
    final DateTime createdAt = metadata.createdAt.toUtc();
    final BackupHeader provisional = BackupHeader(
      formatVersion: BackupFormat.formatVersion,
      createdAt: createdAt,
      appVersion: metadata.appVersion,
      buildNumber: metadata.buildNumber,
      platform: metadata.platform,
      schemaVersion: metadata.schemaVersion,
      kdf: parameters,
      cipherAlgorithm: BackupFormat.cipherAlgorithm,
      nonce: nonceBytes,
      tagLength: BackupFormat.tagLength,
      payloadEncoding: BackupFormat.payloadEncoding,
      payloadCompression: BackupFormat.payloadCompression,
      ciphertext: Uint8List(0),
      mac: Uint8List(0),
    );
    final Uint8List payloadBytes = Uint8List.fromList(
      utf8.encode(
        jsonEncode(buildBackupPayload(metadata: metadata, snapshot: snapshot)),
      ),
    );
    if (payloadBytes.length > limits.maxPayloadBytes) {
      throw const CryptoFailure(kind: CryptoFailureKind.fileTooLarge);
    }
    final Uint8List compressed = deflateBackupPayload(payloadBytes);
    final Uint8List aadBytes = Uint8List.fromList(
      utf8.encode(provisional.canonicalAad()),
    );
    final AesGcmResult encrypted = await encryptBackupAesGcm(
      plaintext: compressed,
      keyBytes: keyBytes,
      nonce: nonceBytes,
      aad: aadBytes,
    );
    final BackupHeader header = BackupHeader(
      formatVersion: provisional.formatVersion,
      createdAt: provisional.createdAt,
      appVersion: provisional.appVersion,
      buildNumber: provisional.buildNumber,
      platform: provisional.platform,
      schemaVersion: provisional.schemaVersion,
      kdf: provisional.kdf,
      cipherAlgorithm: provisional.cipherAlgorithm,
      nonce: provisional.nonce,
      tagLength: provisional.tagLength,
      payloadEncoding: provisional.payloadEncoding,
      payloadCompression: provisional.payloadCompression,
      ciphertext: encrypted.ciphertext,
      mac: encrypted.mac,
    );
    final Uint8List container = serializeBackupHeader(header);
    if (container.length > limits.maxBackupFileBytes) {
      throw const CryptoFailure(kind: CryptoFailureKind.fileTooLarge);
    }
    return EncryptedBackup(
      bytes: container,
      header: header,
      fileName: BackupFormat.backupFileName(createdAt),
    );
  } finally {
    keyBytes.fillRange(0, keyBytes.length, 0);
  }
}

Future<DecodedBackupFile> decryptBackupFile({
  required Uint8List bytes,
  required String passphrase,
  int supportedFormatVersion = BackupFormat.supportedFormatVersion,
  int currentSchemaVersion = BackupFormat.schemaVersion,
  BackupLimits limits = const BackupLimits(),
  Map<int, BackupPayloadMigration> migrations =
      const <int, BackupPayloadMigration>{},
}) async {
  final BackupHeader header = parseBackupHeader(
    bytes,
    supportedFormatVersion: supportedFormatVersion,
    currentSchemaVersion: currentSchemaVersion,
    limits: limits,
  );
  final Uint8List keyBytes = await deriveBackupKeyBytes(
    passphrase: passphrase,
    salt: header.kdf.salt,
    parameters: header.kdf,
  );
  final Uint8List compressed;
  try {
    compressed = await decryptBackupAesGcm(
      ciphertext: header.ciphertext,
      mac: header.mac,
      keyBytes: keyBytes,
      nonce: header.nonce,
      aad: Uint8List.fromList(utf8.encode(header.canonicalAad())),
    );
  } finally {
    keyBytes.fillRange(0, keyBytes.length, 0);
  }

  final Uint8List payloadBytes = inflateBackupPayloadBounded(
    compressed,
    maxBytes: limits.maxPayloadBytes,
  );
  final Map<String, Object?> rawPayload;
  try {
    final Object? decoded = jsonDecode(utf8.decode(payloadBytes));
    rawPayload = expectBackupMap(decoded);
  } on FormatException {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }

  if (expectBackupString(rawPayload, 'format') != BackupFormat.payloadFormat) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
  }
  final int payloadFormatVersion = expectBackupInt(rawPayload, 'formatVersion');
  if (payloadFormatVersion > supportedFormatVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupportedVersion);
  }
  if (payloadFormatVersion != header.formatVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final int payloadSchemaVersion = expectBackupInt(rawPayload, 'schemaVersion');
  if (payloadSchemaVersion > currentSchemaVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupportedVersion);
  }
  if (payloadSchemaVersion != header.schemaVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final String exportedAt = expectBackupString(rawPayload, 'exportedAt');
  if (!BackupFormat.isValidCreatedAt(exportedAt)) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final Map<String, Object?> app = expectBackupMap(rawPayload['app']);
  if (expectBackupString(app, 'version') != header.appVersion ||
      expectBackupInt(app, 'buildNumber') != header.buildNumber) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }

  Map<String, Object?> payload = rawPayload;
  if (payloadSchemaVersion < currentSchemaVersion) {
    payload = migrateBackupPayload(
      rawPayload,
      fromVersion: payloadSchemaVersion,
      toVersion: currentSchemaVersion,
      migrations: migrations,
    );
  }
  _validatePayloadTables(payload);
  return DecodedBackupFile(header: header, payload: payload);
}

/// Applies logical JSON migrations from [fromVersion] up to [toVersion].
///
/// Identity migrations are allowed when a schema change does not alter the
/// exported fields; registered steps can transform the payload map.
Map<String, Object?> migrateBackupPayload(
  Map<String, Object?> payload, {
  required int fromVersion,
  required int toVersion,
  Map<int, BackupPayloadMigration> migrations =
      const <int, BackupPayloadMigration>{},
}) {
  if (fromVersion > toVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupportedVersion);
  }
  Map<String, Object?> current = Map<String, Object?>.from(payload);
  for (int version = fromVersion; version < toVersion; version++) {
    final BackupPayloadMigration? migration = migrations[version];
    if (migration != null) {
      current = migration(current);
    }
    current = Map<String, Object?>.from(current)
      ..['schemaVersion'] = version + 1;
  }
  return current;
}

void _validatePayloadTables(Map<String, Object?> payload) {
  final Map<String, Object?> counts = expectBackupMap(payload['counts']);
  final Map<String, Object?> data = expectBackupMap(payload['data']);
  for (final String key in backupPayloadTableKeys) {
    final Object? countValue = counts[key];
    final Object? rowsValue = data[key];
    if (countValue is! int || countValue < 0 || rowsValue is! List) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    if (rowsValue.length != countValue) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    for (final Object? row in rowsValue) {
      if (row is! Map) {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      for (final Object? keyValue in row.keys) {
        if (keyValue is! String) {
          throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
        }
      }
    }
  }
  final Object? preferencesRows = data['userPreferences'];
  if (preferencesRows is List && preferencesRows.length > 1) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
}
