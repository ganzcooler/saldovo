/// Typed failures thrown at repository/service boundaries.
///
/// Presentation maps these centrally to German messages and never shows raw
/// technical details or financial data.
sealed class AppFailure implements Exception {
  const AppFailure();
}

/// Input validation failed.
final class ValidationFailure extends AppFailure {
  const ValidationFailure({this.field});

  /// Optional technical field identifier; never shown to the user.
  final String? field;
}

/// A requested entity or route was not found.
final class NotFoundFailure extends AppFailure {
  const NotFoundFailure({this.resource});

  /// Optional technical resource identifier; never shown to the user.
  final String? resource;
}

/// Encryption, decryption or integrity check failed.
final class CryptoFailure extends AppFailure {
  const CryptoFailure({this.kind = CryptoFailureKind.generic});

  final CryptoFailureKind kind;
}

enum CryptoFailureKind { generic, wrongPassphrase, unsupportedVersion }

/// CSV parsing, validation or commit failed.
final class ImportFailure extends AppFailure {
  const ImportFailure({this.kind = ImportFailureKind.generic});

  final ImportFailureKind kind;
}

enum ImportFailureKind { generic, parse, validation, commit, unsupportedFormat }

/// Local storage read or write failed.
final class StorageFailure extends AppFailure {
  const StorageFailure({this.kind = StorageFailureKind.generic});

  final StorageFailureKind kind;
}

enum StorageFailureKind { generic, full, corrupt }
