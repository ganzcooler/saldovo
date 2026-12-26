import 'package:uuid/uuid.dart';

const Uuid _uuid = Uuid();

/// Generates a new UUIDv7 for domain identities.
///
/// UUIDv4 values from older backups remain valid; this generator is only used
/// for newly created entities.
String generateUuidV7() => _uuid.v7();
