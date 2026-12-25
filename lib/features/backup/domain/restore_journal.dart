import 'dart:convert';

import '../../../core/errors/app_failure.dart';

enum RestoreJournalState { prepared, swapping, verifying, done }

/// Durable restore journal record. Contains only file paths and state, never a
/// passphrase or derived key.
class RestoreJournal {
  const RestoreJournal({
    required this.state,
    required this.livePath,
    required this.stagedPath,
    required this.backupPath,
    required this.startedAt,
  });

  final RestoreJournalState state;
  final String livePath;
  final String stagedPath;
  final String backupPath;
  final DateTime startedAt;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'state': state.name,
      'livePath': livePath,
      'stagedPath': stagedPath,
      'backupPath': backupPath,
      'startedAt': startedAt.toUtc().toIso8601String(),
    };
  }

  String encode() => jsonEncode(toJson());

  static RestoreJournal decode(String text) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    if (decoded is! Map) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    final Object? stateName = decoded['state'];
    final Object? livePath = decoded['livePath'];
    final Object? stagedPath = decoded['stagedPath'];
    final Object? backupPath = decoded['backupPath'];
    final Object? startedAt = decoded['startedAt'];
    if (stateName is! String ||
        livePath is! String ||
        stagedPath is! String ||
        backupPath is! String ||
        startedAt is! String) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    RestoreJournalState? state;
    for (final RestoreJournalState candidate in RestoreJournalState.values) {
      if (candidate.name == stateName) {
        state = candidate;
        break;
      }
    }
    final DateTime? parsedStartedAt = DateTime.tryParse(startedAt);
    if (state == null ||
        livePath.isEmpty ||
        stagedPath.isEmpty ||
        backupPath.isEmpty ||
        parsedStartedAt == null) {
      throw const CryptoFailure(kind: CryptoFailureKind.corrupt);
    }
    return RestoreJournal(
      state: state,
      livePath: livePath,
      stagedPath: stagedPath,
      backupPath: backupPath,
      startedAt: parsedStartedAt.toUtc(),
    );
  }
}
