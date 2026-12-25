import 'dart:convert';
import 'dart:math';

import 'backup_common_passwords.dart';
import 'backup_diceware_words.dart';
import 'backup_text.dart';

export 'backup_text.dart';

const int minBackupPassphraseCharacters = 12;
const int maxBackupPassphraseUtf8Bytes = 1024;

enum BackupPassphraseStrength { veryWeak, weak, fair, good, strong }

extension BackupPassphraseStrengthScore on BackupPassphraseStrength {
  int get score => index;

  /// Scores below 2 are hard-blocked by policy.
  bool get isHardBlocked => score < 2;
}

enum BackupPassphraseIssue { empty, tooShort, tooLong, common, tooWeak }

class BackupPassphraseAnalysis {
  const BackupPassphraseAnalysis({
    required this.normalized,
    required this.characterCount,
    required this.utf8ByteLength,
    required this.strength,
    required this.isCommon,
    required this.issue,
  });

  final String normalized;
  final int characterCount;
  final int utf8ByteLength;
  final BackupPassphraseStrength strength;
  final bool isCommon;
  final BackupPassphraseIssue? issue;

  bool get isBlocked => issue != null;
  bool get canExport => !isBlocked;
  bool get isWarning => !isBlocked && strength == BackupPassphraseStrength.fair;
  bool get isStrong =>
      !isBlocked && strength.score >= BackupPassphraseStrength.good.score;
}

BackupPassphraseAnalysis analyzeBackupPassphrase(String raw) {
  final String normalized = normalizeBackupPassphrase(raw);
  final int characters = normalized.runes.length;
  final int byteLength = utf8.encode(normalized).length;

  BackupPassphraseIssue? issue;
  BackupPassphraseStrength strength = BackupPassphraseStrength.veryWeak;
  bool common = false;

  if (raw.isEmpty) {
    issue = BackupPassphraseIssue.empty;
  } else if (characters < minBackupPassphraseCharacters) {
    issue = BackupPassphraseIssue.tooShort;
    strength = BackupPassphraseStrength.veryWeak;
  } else if (byteLength > maxBackupPassphraseUtf8Bytes) {
    issue = BackupPassphraseIssue.tooLong;
    strength = BackupPassphraseStrength.veryWeak;
  } else if (isCommonBackupPassword(normalized)) {
    common = true;
    issue = BackupPassphraseIssue.common;
    strength = BackupPassphraseStrength.veryWeak;
  } else {
    strength = estimateBackupPassphraseStrength(normalized);
    if (strength.isHardBlocked) {
      issue = BackupPassphraseIssue.tooWeak;
    }
  }

  return BackupPassphraseAnalysis(
    normalized: normalized,
    characterCount: characters,
    utf8ByteLength: byteLength,
    strength: strength,
    isCommon: common,
    issue: issue,
  );
}

bool backupPassphrasesMatch(String rawPassphrase, String rawConfirmation) {
  return normalizeBackupPassphrase(rawPassphrase) ==
      normalizeBackupPassphrase(rawConfirmation);
}

final Set<String> _commonPasswordSet = <String>{
  for (final String password in backupCommonPasswords) password.toLowerCase(),
};

final Set<String> _commonPasswordStems = <String>{
  for (final String password in _commonPasswordSet)
    if (_stripTrailingDigits(password).length >= 4)
      _stripTrailingDigits(password),
};

final Set<String> _dicewareWordSet = backupDicewareWords.toSet();

String _stripTrailingDigits(String value) {
  return value.replaceFirst(RegExp(r'[0-9]+$'), '');
}

String _alphanumericOnly(String value) {
  return value.replaceAll(RegExp(r'[^a-z0-9]'), '');
}

bool isCommonBackupPassword(String normalized) {
  final String lower = normalized.toLowerCase();
  final String trimmed = lower.trim();
  final String alphanumeric = _alphanumericOnly(lower);
  final Set<String> candidates = <String>{
    lower,
    trimmed,
    alphanumeric,
    lower.replaceAll(RegExp(r'\s+'), ''),
  };
  for (final String candidate in candidates) {
    if (candidate.isEmpty) {
      continue;
    }
    if (_commonPasswordSet.contains(candidate)) {
      return true;
    }
    final String stem = _stripTrailingDigits(candidate);
    if (stem.length >= 4 && _commonPasswordStems.contains(stem)) {
      return true;
    }
  }
  return false;
}

BackupPassphraseStrength estimateBackupPassphraseStrength(String normalized) {
  final List<int> runes = normalized.runes.toList(growable: false);
  if (runes.length < minBackupPassphraseCharacters) {
    return BackupPassphraseStrength.veryWeak;
  }
  if (runes.toSet().length <= 1) {
    return BackupPassphraseStrength.veryWeak;
  }

  final String lower = normalized.toLowerCase();
  final List<String> tokens = lower
      .split(RegExp(r'''[\s,.;:!?\-_/\\|()+*&^%$#@~`"'\[\]{}<>]+'''))
      .where((String token) => token.isNotEmpty)
      .toList(growable: false);
  final bool allDiceware =
      tokens.isNotEmpty &&
      tokens.every((String token) => _dicewareWordSet.contains(token));

  double bits;
  if (allDiceware) {
    // Each word comes from a 7776-word list.
    bits = tokens.length * (log(7776) / ln2);
  } else {
    bits = runes.length * (log(_characterPoolSize(normalized)) / ln2);
    final double uniqueRatio = runes.toSet().length / runes.length;
    if (uniqueRatio < 0.35) {
      bits *= 0.35;
    } else if (uniqueRatio < 0.5) {
      bits *= 0.7;
    }
    if (_isRepeatedSubstring(lower)) {
      bits *= 0.4;
    }
    if (_containsKeyboardOrDigitSequence(lower)) {
      bits = min(bits, 22);
    } else if (_containsAlphabeticSequence(lower)) {
      bits = min(bits, 24);
    }
  }

  if (bits < 28) {
    return BackupPassphraseStrength.weak;
  }
  if (bits < 40) {
    return BackupPassphraseStrength.fair;
  }
  if (bits < 55) {
    return BackupPassphraseStrength.good;
  }
  return BackupPassphraseStrength.strong;
}

int _characterPoolSize(String value) {
  int pool = 0;
  if (RegExp(r'[a-z]').hasMatch(value)) {
    pool += 26;
  }
  if (RegExp(r'[A-Z]').hasMatch(value)) {
    pool += 26;
  }
  if (RegExp(r'[0-9]').hasMatch(value)) {
    pool += 10;
  }
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(value)) {
    pool += 33;
  }
  if (RegExp(r'[^\x00-\x7F]').hasMatch(value)) {
    pool += 100;
  }
  return pool == 0 ? 1 : pool;
}

bool _isRepeatedSubstring(String value) {
  final int length = value.length;
  for (int period = 1; period <= length ~/ 2; period++) {
    if (length % period != 0) {
      continue;
    }
    bool repeated = true;
    for (int i = period; i < length; i++) {
      if (value[i] != value[i - period]) {
        repeated = false;
        break;
      }
    }
    if (repeated) {
      return true;
    }
  }
  return false;
}

bool _containsKeyboardOrDigitSequence(String value) {
  const List<String> rows = <String>[
    'qwertyuiop',
    'asdfghjkl',
    'zxcvbnm',
    '1234567890',
  ];
  for (final String row in rows) {
    final String reversed = row.split('').reversed.join();
    for (int i = 0; i + 4 <= row.length; i++) {
      final String window = row.substring(i, i + 4);
      if (value.contains(window)) {
        return true;
      }
    }
    for (int i = 0; i + 4 <= reversed.length; i++) {
      if (value.contains(reversed.substring(i, i + 4))) {
        return true;
      }
    }
  }
  return false;
}

bool _containsAlphabeticSequence(String value) {
  int ascending = 1;
  int descending = 1;
  for (int i = 1; i < value.length; i++) {
    final int previous = value.codeUnitAt(i - 1);
    final int current = value.codeUnitAt(i);
    if (current == previous + 1) {
      ascending++;
      descending = 1;
    } else if (current == previous - 1) {
      descending++;
      ascending = 1;
    } else {
      ascending = 1;
      descending = 1;
    }
    if (ascending >= 4 || descending >= 4) {
      return true;
    }
  }
  return false;
}

/// Generates a five- or six-word passphrase from the bundled Diceware list.
String generateBackupPassphrase({
  Random? random,
  List<String>? words,
  int? wordCount,
}) {
  final Random source = random ?? Random.secure();
  final List<String> pool = words ?? backupDicewareWords;
  if (pool.isEmpty) {
    throw const FormatException('No passphrase words available');
  }
  if (wordCount != null && (wordCount < 5 || wordCount > 6)) {
    throw ArgumentError.value(wordCount, 'wordCount', 'Must be 5 or 6');
  }
  final int count = wordCount ?? 5 + source.nextInt(2);
  return List<String>.generate(
    count,
    (_) => pool[source.nextInt(pool.length)],
    growable: false,
  ).join(' ');
}
