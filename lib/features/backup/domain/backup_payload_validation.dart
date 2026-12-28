import '../../../core/domain/name_key.dart';
import '../../../core/errors/app_failure.dart';
import '../../accounts/domain/account_validation.dart';
import 'backup_format.dart';
import 'backup_payload_schema.dart';

/// Validated logical rows ready for staging import.
class ValidatedBackupPayload {
  const ValidatedBackupPayload({required this.tables, required this.counts});

  final Map<String, List<Map<String, Object?>>> tables;
  final Map<String, int> counts;
}

final RegExp _canonicalUuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);

bool isCanonicalUuid(String value) => _canonicalUuid.hasMatch(value);

/// Validates payload counts, required fields, field types, UUIDs, duplicate
/// IDs and references after schema migration. Unknown fields are ignored.
ValidatedBackupPayload validateBackupPayload(
  Map<String, Object?> payload, {
  int? currentSchemaVersion,
}) {
  final Object? format = payload['format'];
  if (format != BackupFormat.payloadFormat) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupported);
  }
  final Object? payloadFormatVersion = payload['formatVersion'];
  if (payloadFormatVersion is! int ||
      payloadFormatVersion > BackupFormat.supportedFormatVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupportedVersion);
  }
  final Object? payloadSchemaVersion = payload['schemaVersion'];
  if (payloadSchemaVersion is! int) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  if (currentSchemaVersion != null &&
      payloadSchemaVersion > currentSchemaVersion) {
    throw const CryptoFailure(kind: CryptoFailureKind.unsupportedVersion);
  }

  final Object? rawCounts = payload['counts'];
  final Object? rawData = payload['data'];
  if (rawCounts is! Map || rawData is! Map) {
    throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
  }
  final Map<String, Object?> counts = _stringKeyedMap(rawCounts);
  final Map<String, Object?> data = _stringKeyedMap(rawData);

  final Map<String, List<Map<String, Object?>>> normalizedTables =
      <String, List<Map<String, Object?>>>{};

  // First pass: validate every row shape and collect IDs per table.
  final Map<String, Set<String>> idsByTable = <String, Set<String>>{};
  final Set<String> allUuidIds = <String>{};
  for (final BackupTableSpec spec in backupPayloadTableSpecs) {
    final Object? countValue = counts[spec.payloadKey];
    final Object? rowsValue = data[spec.payloadKey];
    if (countValue is! int || countValue < 0 || rowsValue is! List) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    if (countValue != rowsValue.length) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    if (spec.payloadKey == 'userPreferences' && rowsValue.length > 1) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[];
    final Set<String> tableIds = <String>{};
    for (final Object? rawRow in rowsValue) {
      if (rawRow is! Map) {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      final Map<String, Object?> source = _stringKeyedMap(rawRow);
      final Map<String, Object?> row = <String, Object?>{};
      for (final BackupColumnSpec column in spec.columns) {
        final bool present = source.containsKey(column.name);
        final Object? value = present ? source[column.name] : null;
        if (value == null) {
          if (!column.nullable) {
            throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
          }
          row[column.name] = null;
          continue;
        }
        row[column.name] = _normalizeField(column, value);
      }
      final Object? rawId = row['id'];
      if (rawId is String) {
        if (!tableIds.add(rawId)) {
          throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
        }
        final bool uuidTable = spec.column('id')?.kind == BackupColumnKind.uuid;
        if (uuidTable && !allUuidIds.add(rawId)) {
          throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
        }
      }
      rows.add(row);
    }
    idsByTable[spec.payloadKey] = tableIds;
    normalizedTables[spec.payloadKey] = rows;
  }

  // Second pass: every foreign key must resolve inside the same backup.
  for (final BackupTableSpec spec in backupPayloadTableSpecs) {
    for (final Map<String, Object?> row in normalizedTables[spec.payloadKey]!) {
      for (final BackupColumnSpec column in spec.columns) {
        final String? referenceKey = column.references;
        if (referenceKey == null) {
          continue;
        }
        final Object? value = row[column.name];
        if (value == null) {
          continue;
        }
        final String referencedId = value as String;
        if (!(idsByTable[referenceKey]?.contains(referencedId) ?? false)) {
          throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
        }
      }
    }
  }

  // Semantic field checks that SQLite CHECK constraints do not cover.
  for (final Map<String, Object?> row in normalizedTables['accounts']!) {
    final Object? iban = row['iban'];
    if (iban is String && !isValidIban(iban)) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    if (row['name_key'] != normalizeNameKey(row['name']! as String)) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
  }
  for (final Map<String, Object?> row in normalizedTables['categories']!) {
    if (row['name_key'] != normalizeNameKey(row['name']! as String)) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
  }

  return ValidatedBackupPayload(
    tables: normalizedTables,
    counts: <String, int>{
      for (final BackupTableSpec spec in backupPayloadTableSpecs)
        spec.payloadKey: normalizedTables[spec.payloadKey]!.length,
    },
  );
}

Map<String, Object?> _stringKeyedMap(Map<Object?, Object?> raw) {
  final Map<String, Object?> result = <String, Object?>{};
  for (final MapEntry<Object?, Object?> entry in raw.entries) {
    final Object? key = entry.key;
    if (key is! String) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    result[key] = entry.value;
  }
  return result;
}

Object _normalizeField(BackupColumnSpec column, Object value) {
  switch (column.kind) {
    case BackupColumnKind.text:
      if (value is! String) {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      return value;
    case BackupColumnKind.integer:
      if (value is! int) {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      return value;
    case BackupColumnKind.real:
      if (value is! num) {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      return value.toDouble();
    case BackupColumnKind.boolean:
      if (value is! bool) {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      return value;
    case BackupColumnKind.uuid:
      if (value is! String || !isCanonicalUuid(value)) {
        throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
      }
      return value;
  }
}

/// Payload schema migrations keyed by the source schema version.
///
/// Schema version 1 is the first released backup schema and needs none yet.
const Map<int, Map<String, Object?> Function(Map<String, Object?>)>
backupSchemaMigrations =
    <int, Map<String, Object?> Function(Map<String, Object?>)>{};
