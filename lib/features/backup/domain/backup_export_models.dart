/// Cancellation signal for backup export phases before Share/SAF.
class BackupCancelToken {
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
      throw const BackupExportCancelled();
    }
  }
}

class BackupExportCancelled implements Exception {
  const BackupExportCancelled();
}

enum BackupExportPhase { encrypting, preparingFile }

enum BackupExportTarget { share, saveToFile }

class BackupExportOutcome {
  const BackupExportOutcome.success({
    required String this.fileName,
    required DateTime this.lastBackupAt,
  }) : succeeded = true;

  const BackupExportOutcome.cancelled()
    : succeeded = false,
      fileName = null,
      lastBackupAt = null;

  final bool succeeded;
  final String? fileName;
  final DateTime? lastBackupAt;
}
