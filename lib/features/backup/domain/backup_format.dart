import 'dart:convert';
import 'dart:typed_data';

import '../../../core/errors/app_failure.dart';

/// Constants and container parsing for the Saldovo backup format v1.
abstract final class BackupFormat {
  static const String magic = 'SALDOVO-BACKUP';
  static const int formatVersion = 1;
  static const int supportedFormatVersion = 1;
  static const int schemaVersion = 1;

  static const String payloadFormat = 'saldovo-data';
  static const String platform = 'android';

  static const String kdfAlgorithm = 'argon2id';
  static const int kdfVersion = 19;
  static const int kdfMemoryKiB = 65536;
  static const int kdfIterations = 3;
  static const int kdfParallelism = 1;
  static const int kdfOutputBytes = 32;
  static const int kdfMinMemoryKiB = 19456;
  static const int kdfMaxMemoryKiB = 131072;
  static const int kdfMinIterations = 1;
  static const int kdfMaxIterations = 10;
  static const int kdfMinParallelism = 1;
  static const int kdfMaxParallelism = 4;
  static const int saltBytes = 16;
  static const int minSaltBytes = 16;
  static const int maxSaltBytes = 64;

  static const String cipherAlgorithm = 'AES-256-GCM';
  static const int nonceBytes = 12;
  static const int tagLength = 16;

  static const String payloadEncoding = 'json';
  static const String payloadCompression = 'deflate';

  static const int maxBackupFileBytes = 64 * 1024 * 1024;
  static const int maxPayloadBytes = 128 * 1024 * 1024;

  static const String fileNamePrefix = 'saldovo-backup-';
  static const String fileExtension = '.saldovo';
  static const String mimeType = 'application/octet-stream';

  static final RegExp _appVersionPattern = RegExp(r'^[0-9A-Za-z.+-]+$');
  static final RegExp _createdAtPattern = RegExp(
    r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$',
  );

  static bool isValidAppVersion(String version) {
    return version.isNotEmpty &&
        !version.contains('\n') &&
        _appVersionPattern.hasMatch(version);
  }

  static bool isValidCreatedAt(String value) {
    return _createdAtPattern.hasMatch(value) &&
        DateTime.tryParse(value) != null;
  }

  /// Canonical RFC 3339 UTC timestamp with exactly millisecond precision.
  ///
  /// [DateTime.now] carries microseconds; truncating keeps header, AAD and
  /// payload timestamps accepted by [isValidCreatedAt].
  static String formatUtcTimestamp(DateTime value) {
    final DateTime utc = value.toUtc();
    final DateTime truncated = DateTime.utc(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      utc.minute,
      utc.second,
      utc.millisecond,
    );
    return truncated.toIso8601String();
  }

  static DateTime truncateToMilliseconds(DateTime value) {
    return DateTime.parse(formatUtcTimestamp(value));
  }

  /// UTC filename with no user, account or amount information.
  static String backupFileName(DateTime createdAt) {
    final DateTime utc = createdAt.toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    final String stamp =
        '${utc.year.toString().padLeft(4, '0')}'
        '${two(utc.month)}'
        '${two(utc.day)}-'
        '${two(utc.hour)}'
        '${two(utc.minute)}'
        '${two(utc.second)}';
    return '$fileNamePrefix$stamp$fileExtension';
  }
}

/// Size limits, injectable for tests of the boundary behaviour.
class BackupLimits {
  const BackupLimits({
    this.maxBackupFileBytes = BackupFormat.maxBackupFileBytes,
    this.maxPayloadBytes = BackupFormat.maxPayloadBytes,
  });

  final int maxBackupFileBytes;
  final int maxPayloadBytes;
}

/// Argon2id profile written into the backup header.
class BackupKdfProfile {
  const BackupKdfProfile({
    required this.label,
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
  });

  final String label;
  final int memoryKiB;
  final int iterations;
  final int parallelism;

  static const BackupKdfProfile defaultProfile = BackupKdfProfile(
    label: 'default',
    memoryKiB: BackupFormat.kdfMemoryKiB,
    iterations: BackupFormat.kdfIterations,
    parallelism: BackupFormat.kdfParallelism,
  );

  static const BackupKdfProfile lowEnd = BackupKdfProfile(
    label: 'low-end',
    memoryKiB: 32768,
    iterations: 3,
    parallelism: 1,
  );

  static const BackupKdfProfile minimum = BackupKdfProfile(
    label: 'minimum',
    memoryKiB: 19456,
    iterations: 2,
    parallelism: 1,
  );

  static const List<BackupKdfProfile> supportedProfiles = <BackupKdfProfile>[
    defaultProfile,
    lowEnd,
    minimum,
  ];

  BackupKdfParameters parameters({required Uint8List salt}) {
    return BackupKdfParameters(
      memoryKiB: memoryKiB,
      iterations: iterations,
      parallelism: parallelism,
      salt: salt,
    );
  }
}

class BackupKdfParameters {
  const BackupKdfParameters({
    this.algorithm = BackupFormat.kdfAlgorithm,
    this.version = BackupFormat.kdfVersion,
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
    required this.salt,
  });

  final String algorithm;
  final int version;
  final int memoryKiB;
  final int iterations;
  final int parallelism;
  final Uint8List salt;

  String get saltBase64 => base64.encode(salt);

  String get profileLabel {
    for (final BackupKdfProfile profile in BackupKdfProfile.supportedProfiles) {
      if (profile.memoryKiB == memoryKiB &&
          profile.iterations == iterations &&
          profile.parallelism == parallelism) {
        return profile.label;
      }
    }
    return 'custom';
  }

  void validateForDecrypt() {
    if (algorithm != BackupFormat.kdfAlgorithm ||
        version != BackupFormat.kdfVersion) {
      throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
    }
    if (memoryKiB < BackupFormat.kdfMinMemoryKiB ||
        memoryKiB > BackupFormat.kdfMaxMemoryKiB ||
        iterations < BackupFormat.kdfMinIterations ||
        iterations > BackupFormat.kdfMaxIterations ||
        parallelism < BackupFormat.kdfMinParallelism ||
        parallelism > BackupFormat.kdfMaxParallelism ||
        salt.length < BackupFormat.minSaltBytes ||
        salt.length > BackupFormat.maxSaltBytes) {
      throw const CryptoFailure(kind: CryptoFailureKind.invalidParameters);
    }
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'algorithm': algorithm,
      'version': version,
      'memoryKiB': memoryKiB,
      'iterations': iterations,
      'parallelism': parallelism,
      'salt': saltBase64,
    };
  }
}

class BackupMetadata {
  const BackupMetadata({
    required this.createdAt,
    required this.exportedAt,
    required this.appVersion,
    required this.buildNumber,
    required this.schemaVersion,
    this.platform = BackupFormat.platform,
  });

  final DateTime createdAt;
  final DateTime exportedAt;
  final String appVersion;
  final int buildNumber;
  final int schemaVersion;
  final String platform;

  void validateForExport() {
    if (!BackupFormat.isValidAppVersion(appVersion)) {
      throw const CryptoFailure(kind: CryptoFailureKind.invalidParameters);
    }
    if (buildNumber < 0 || schemaVersion < 1) {
      throw const CryptoFailure(kind: CryptoFailureKind.invalidParameters);
    }
    if (platform != BackupFormat.platform) {
      throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
    }
  }
}

class BackupHeader {
  const BackupHeader({
    required this.formatVersion,
    required this.createdAt,
    required this.appVersion,
    required this.buildNumber,
    required this.platform,
    required this.schemaVersion,
    required this.kdf,
    required this.cipherAlgorithm,
    required this.nonce,
    required this.tagLength,
    required this.payloadEncoding,
    required this.payloadCompression,
    required this.ciphertext,
    required this.mac,
  });

  final int formatVersion;
  final DateTime createdAt;
  final String appVersion;
  final int buildNumber;
  final String platform;
  final int schemaVersion;
  final BackupKdfParameters kdf;
  final String cipherAlgorithm;
  final Uint8List nonce;
  final int tagLength;
  final String payloadEncoding;
  final String payloadCompression;
  final Uint8List ciphertext;
  final Uint8List mac;

  DateTime get createdAtUtc => createdAt.toUtc();

  String canonicalAad() {
    final String createdAtText = BackupFormat.formatUtcTimestamp(createdAt);
    return <String>[
      'saldovo-backup-v$formatVersion',
      'formatVersion=$formatVersion',
      'createdAt=$createdAtText',
      'appVersion=$appVersion',
      'buildNumber=$buildNumber',
      'platform=$platform',
      'schemaVersion=$schemaVersion',
      'kdf=${kdf.algorithm};version=${kdf.version};memoryKiB=${kdf.memoryKiB};'
          'iterations=${kdf.iterations};parallelism=${kdf.parallelism};'
          'salt=${kdf.saltBase64}',
      'cipher=$cipherAlgorithm;nonce=${base64.encode(nonce)};'
          'tagLength=$tagLength',
      'payload=$payloadEncoding;compression=$payloadCompression;encoding=utf-8',
    ].join('\n');
  }

  BackupHeader withEncryptedPayload({
    required Uint8List ciphertext,
    required Uint8List mac,
  }) {
    return BackupHeader(
      formatVersion: formatVersion,
      createdAt: createdAt,
      appVersion: appVersion,
      buildNumber: buildNumber,
      platform: platform,
      schemaVersion: schemaVersion,
      kdf: kdf,
      cipherAlgorithm: cipherAlgorithm,
      nonce: nonce,
      tagLength: tagLength,
      payloadEncoding: payloadEncoding,
      payloadCompression: payloadCompression,
      ciphertext: ciphertext,
      mac: mac,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'magic': BackupFormat.magic,
      'formatVersion': formatVersion,
      'createdAt': BackupFormat.formatUtcTimestamp(createdAt),
      'app': <String, Object?>{
        'version': appVersion,
        'buildNumber': buildNumber,
        'platform': platform,
      },
      'schemaVersion': schemaVersion,
      'kdf': kdf.toJson(),
      'cipher': <String, Object?>{
        'algorithm': cipherAlgorithm,
        'nonce': base64.encode(nonce),
        'tagLength': tagLength,
      },
      'payload': <String, Object?>{
        'encoding': payloadEncoding,
        'compression': payloadCompression,
        'ciphertext': base64.encode(ciphertext),
      },
      'mac': base64.encode(mac),
    };
  }
}

/// Encodes the canonical container JSON as UTF-8 bytes.
Uint8List serializeBackupHeader(BackupHeader header) {
  return Uint8List.fromList(utf8.encode(jsonEncode(header.toJson())));
}

/// Parses and validates the plaintext container header without running a KDF.
///
/// KDF bounds and algorithm identifiers are checked here so hostile files are
/// rejected before any expensive Argon2id allocation.
BackupHeader parseBackupHeader(
  Uint8List bytes, {
  int supportedFormatVersion = BackupFormat.supportedFormatVersion,
  int currentSchemaVersion = BackupFormat.schemaVersion,
  BackupLimits limits = const BackupLimits(),
}) {
  if (bytes.isEmpty) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  if (bytes.length > limits.maxBackupFileBytes) {
    throw const CryptoFailure(kind: CryptoFailureKind.fileTooLarge);
  }
  final String text;
  final Object? decoded;
  try {
    text = utf8.decode(bytes);
    decoded = jsonDecode(text);
  } on FormatException {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final Map<String, Object?> root = _expectMap(decoded);

  final String magic = _expectString(root, 'magic');
  if (magic != BackupFormat.magic) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
  }

  final int formatVersion = _expectInt(root, 'formatVersion');
  if (formatVersion > supportedFormatVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupportedVersion);
  }
  if (formatVersion < 1) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }

  final String createdAtText = _expectString(root, 'createdAt');
  if (!BackupFormat.isValidCreatedAt(createdAtText)) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final DateTime createdAt = DateTime.parse(createdAtText).toUtc();

  final Map<String, Object?> app = _expectMap(root['app']);
  final String appVersion = _expectString(app, 'version');
  if (!BackupFormat.isValidAppVersion(appVersion)) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final int buildNumber = _expectInt(app, 'buildNumber');
  if (buildNumber < 0) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final String platform = _expectString(app, 'platform');
  if (platform != BackupFormat.platform) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
  }

  final int schemaVersion = _expectInt(root, 'schemaVersion');
  if (schemaVersion > currentSchemaVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupportedVersion);
  }
  if (schemaVersion < 1) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }

  final Map<String, Object?> kdf = _expectMap(root['kdf']);
  final String kdfAlgorithm = _expectString(kdf, 'algorithm');
  if (kdfAlgorithm != BackupFormat.kdfAlgorithm) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
  }
  final int kdfVersion = _expectInt(kdf, 'version');
  if (kdfVersion != BackupFormat.kdfVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
  }
  final int memoryKiB = _expectInt(kdf, 'memoryKiB');
  final int iterations = _expectInt(kdf, 'iterations');
  final int parallelism = _expectInt(kdf, 'parallelism');
  final Uint8List salt = _decodeBase64(
    _expectString(kdf, 'salt'),
    kind: CryptoFailureKind.corrupt,
  );
  final BackupKdfParameters parameters = BackupKdfParameters(
    algorithm: kdfAlgorithm,
    version: kdfVersion,
    memoryKiB: memoryKiB,
    iterations: iterations,
    parallelism: parallelism,
    salt: salt,
  );
  parameters.validateForDecrypt();

  final Map<String, Object?> cipher = _expectMap(root['cipher']);
  final String cipherAlgorithm = _expectString(cipher, 'algorithm');
  if (cipherAlgorithm != BackupFormat.cipherAlgorithm) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
  }
  final Uint8List nonce = _decodeBase64(
    _expectString(cipher, 'nonce'),
    kind: CryptoFailureKind.corrupt,
  );
  final int tagLength = _expectInt(cipher, 'tagLength');
  if (nonce.length != BackupFormat.nonceBytes ||
      tagLength != BackupFormat.tagLength) {
    throw const CryptoFailure(kind: CryptoFailureKind.invalidParameters);
  }

  final Map<String, Object?> payload = _expectMap(root['payload']);
  final String encoding = _expectString(payload, 'encoding');
  final String compression = _expectString(payload, 'compression');
  if (encoding != BackupFormat.payloadEncoding ||
      compression != BackupFormat.payloadCompression) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
  }
  final Uint8List ciphertext = _decodeBase64(
    _expectString(payload, 'ciphertext'),
    kind: CryptoFailureKind.corrupt,
  );
  final Uint8List mac = _decodeBase64(
    _expectString(root, 'mac'),
    kind: CryptoFailureKind.corrupt,
  );
  if (mac.length != BackupFormat.tagLength) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }

  return BackupHeader(
    formatVersion: formatVersion,
    createdAt: createdAt,
    appVersion: appVersion,
    buildNumber: buildNumber,
    platform: platform,
    schemaVersion: schemaVersion,
    kdf: parameters,
    cipherAlgorithm: cipherAlgorithm,
    nonce: nonce,
    tagLength: tagLength,
    payloadEncoding: encoding,
    payloadCompression: compression,
    ciphertext: ciphertext,
    mac: mac,
  );
}

Map<String, Object?> _expectMap(Object? value) {
  if (value is! Map) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final Map<String, Object?> result = <String, Object?>{};
  for (final MapEntry<Object?, Object?> entry in value.entries) {
    final Object? key = entry.key;
    if (key is! String) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    result[key] = entry.value;
  }
  return result;
}

String _expectString(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value is! String) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  return value;
}

int _expectInt(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value is! int) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  return value;
}

Uint8List _decodeBase64(String value, {required CryptoFailureKind kind}) {
  if (value.isEmpty ||
      value.length % 4 != 0 ||
      !RegExp(r'^[A-Za-z0-9+/]*={0,2}$').hasMatch(value)) {
    throw CryptoFailure(kind: kind);
  }
  try {
    final Uint8List decoded = base64.decode(value);
    if (base64.encode(decoded) != value) {
      throw CryptoFailure(kind: kind);
    }
    return decoded;
  } on FormatException {
    throw CryptoFailure(kind: kind);
  }
}

/// Exposed for callers that also need to parse payload JSON maps.
Map<String, Object?> expectBackupMap(Object? value) => _expectMap(value);
String expectBackupString(Map<String, Object?> map, String key) =>
    _expectString(map, key);
int expectBackupInt(Map<String, Object?> map, String key) =>
    _expectInt(map, key);
