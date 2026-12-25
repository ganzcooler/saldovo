import 'dart:typed_data';

import 'backup_format.dart';

class PickedBackupFile {
  const PickedBackupFile({
    required this.fileName,
    required this.bytes,
    this.knownSize,
  });

  final String fileName;
  final Uint8List bytes;
  final int? knownSize;
}

class BackupHeaderPreview {
  const BackupHeaderPreview({
    required this.createdAt,
    required this.appVersion,
    required this.buildNumber,
    required this.schemaVersion,
    required this.formatVersion,
    required this.kdfProfileLabel,
    required this.kdfMemoryKiB,
    required this.kdfIterations,
    required this.kdfParallelism,
  });

  factory BackupHeaderPreview.fromHeader(BackupHeader header) {
    return BackupHeaderPreview(
      createdAt: header.createdAtUtc,
      appVersion: header.appVersion,
      buildNumber: header.buildNumber,
      schemaVersion: header.schemaVersion,
      formatVersion: header.formatVersion,
      kdfProfileLabel: header.kdf.profileLabel,
      kdfMemoryKiB: header.kdf.memoryKiB,
      kdfIterations: header.kdf.iterations,
      kdfParallelism: header.kdf.parallelism,
    );
  }

  final DateTime createdAt;
  final String appVersion;
  final int buildNumber;
  final int schemaVersion;
  final int formatVersion;
  final String kdfProfileLabel;
  final int kdfMemoryKiB;
  final int kdfIterations;
  final int kdfParallelism;
}

/// Verified and normalized restore-ready data; never retains the passphrase.
class RestorePlan {
  const RestorePlan({
    required this.preview,
    required this.tables,
    required this.counts,
    required this.sourceFileName,
    required this.sourceBytes,
  });

  final BackupHeaderPreview preview;
  final Map<String, List<Map<String, Object?>>> tables;
  final Map<String, int> counts;
  final String sourceFileName;
  final int sourceBytes;

  int countFor(String key) => counts[key] ?? 0;
}

enum RestorePhase { decrypting, staging, swapping, verifying, finishing }

class RestoreExecutionOutcome {
  const RestoreExecutionOutcome({required this.counts});

  final Map<String, int> counts;
}

/// Cancellation signal for restore work before the atomic swap begins.
class BackupRestoreCancelToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = <void Function()>[];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) {
      return;
    }
    _cancelled = true;
    final List<void Function()> listeners = List<void Function()>.of(
      _listeners,
    );
    _listeners.clear();
    for (final void Function() listener in listeners) {
      listener();
    }
  }

  void addListener(void Function() listener) {
    if (_cancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void throwIfCancelled() {
    if (_cancelled) {
      throw const BackupRestoreCancelled();
    }
  }
}

class BackupRestoreCancelled implements Exception {
  const BackupRestoreCancelled();
}

/// Raised when the automatic rollback after a failed swap also fails. The
/// journal remains in place for the blocking startup recovery screen.
class RestoreRollbackFailure implements Exception {
  const RestoreRollbackFailure({this.cause});

  final Object? cause;
}

/// Raised by startup journal recovery when neither completing nor rolling back
/// the interrupted restore is possible.
class RestoreRecoveryFailure implements Exception {
  const RestoreRecoveryFailure({this.cause});

  final Object? cause;
}
