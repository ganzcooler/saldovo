import '../l10n/l10n.dart';
import 'app_failure.dart';

/// Central mapping from any error to a German user-facing message.
///
/// Unknown errors always produce the generic message; raw messages, paths,
/// SQL fragments, identifiers or financial values are never surfaced.
String appErrorMessage(Object error, AppLocalizations l10n) {
  return switch (error) {
    ValidationFailure() => l10n.errorValidation,
    NotFoundFailure() => l10n.errorNotFound,
    CryptoFailure(kind: CryptoFailureKind.wrongPassphrase) =>
      l10n.errorCryptoWrongPassphrase,
    CryptoFailure(kind: CryptoFailureKind.unsupportedVersion) =>
      l10n.errorCryptoUnsupportedVersion,
    CryptoFailure(kind: CryptoFailureKind.unsupported) =>
      l10n.errorCryptoUnsupported,
    CryptoFailure(kind: CryptoFailureKind.invalidParameters) =>
      l10n.errorCryptoInvalidParameters,
    CryptoFailure(kind: CryptoFailureKind.fileTooLarge) =>
      l10n.errorCryptoFileTooLarge,
    CryptoFailure(kind: CryptoFailureKind.corrupt) => l10n.errorCryptoCorrupt,
    CryptoFailure() => l10n.errorCrypto,
    ImportFailure() => l10n.errorImport,
    StorageFailure(kind: StorageFailureKind.full) => l10n.errorStorageFull,
    StorageFailure(kind: StorageFailureKind.corrupt) =>
      l10n.errorStorageCorrupt,
    StorageFailure(kind: StorageFailureKind.read) => l10n.errorStorageRead,
    StorageFailure() => l10n.errorStorage,
    _ => l10n.errorUnexpected,
  };
}
