import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/backup/domain/backup_diceware_words.dart';
import 'package:saldovo/features/backup/domain/passphrase_policy.dart';

void main() {
  test('requires at least 12 characters without trimming spaces', () {
    expect(analyzeBackupPassphrase('').issue, BackupPassphraseIssue.empty);
    expect(
      analyzeBackupPassphrase('short').issue,
      BackupPassphraseIssue.tooShort,
    );
    expect(
      analyzeBackupPassphrase('elevenchars').issue,
      BackupPassphraseIssue.tooShort,
    );
    // Leading/trailing spaces count and are never trimmed.
    final BackupPassphraseAnalysis spaces = analyzeBackupPassphrase(
      '  spaces  pass  ',
    );
    expect(spaces.normalized, '  spaces  pass  ');
    expect(spaces.issue, isNot(BackupPassphraseIssue.tooShort));
    expect(analyzeBackupPassphrase('twelve chars').canExport, isTrue);
  });

  test('limits passphrases to 1024 UTF-8 bytes after NFC', () {
    String diverse(int length) => List<String>.generate(
      length,
      (int i) => String.fromCharCode(33 + (i * 37) % 94),
    ).join();

    final String valid = diverse(1024);
    final BackupPassphraseAnalysis accepted = analyzeBackupPassphrase(valid);
    expect(accepted.issue, isNull);
    expect(accepted.canExport, isTrue);

    final String tooLongAscii = diverse(1025);
    expect(
      analyzeBackupPassphrase(tooLongAscii).issue,
      BackupPassphraseIssue.tooLong,
    );

    // 'ä' is 2 UTF-8 bytes, so 513 characters exceed 1024 bytes.
    expect(
      analyzeBackupPassphrase('ä' * 512).issue,
      isNot(BackupPassphraseIssue.tooLong),
    );
    final String tooLongUnicode = 'ä' * 513;
    expect(
      analyzeBackupPassphrase(tooLongUnicode).issue,
      BackupPassphraseIssue.tooLong,
    );
  });

  test('NFC-normalizes passphrase and confirmation comparison', () {
    const String composed = 'Überlegung12';
    const String decomposed = 'U\u0308berlegung12';
    expect(normalizeBackupPassphrase(decomposed), composed);
    expect(backupPassphrasesMatch(composed, decomposed), isTrue);
    expect(analyzeBackupPassphrase(decomposed).normalized, composed);
  });

  test('hard-blocks common passphrases and low scores', () {
    expect(
      analyzeBackupPassphrase('password12345').issue,
      BackupPassphraseIssue.common,
    );
    expect(
      analyzeBackupPassphrase('passwort12345').issue,
      BackupPassphraseIssue.common,
    );
    expect(
      analyzeBackupPassphrase('letmein!!!!!').issue,
      BackupPassphraseIssue.common,
    );

    final BackupPassphraseAnalysis weak = analyzeBackupPassphrase(
      'abacus abdomen',
    );
    expect(weak.strength.isHardBlocked, isTrue);
    expect(weak.issue, BackupPassphraseIssue.tooWeak);
    expect(weak.canExport, isFalse);

    final BackupPassphraseAnalysis repeated = analyzeBackupPassphrase(
      'aaaaaaaaaaaa',
    );
    expect(repeated.canExport, isFalse);

    final BackupPassphraseAnalysis sequence = analyzeBackupPassphrase(
      'abcdefghijkl',
    );
    expect(sequence.canExport, isFalse);

    final BackupPassphraseAnalysis keyboard = analyzeBackupPassphrase(
      'qwertyuiop12',
    );
    expect(keyboard.canExport, isFalse);
  });

  test('warns at score 2 and shows green from score 3', () {
    final BackupPassphraseAnalysis warning = analyzeBackupPassphrase(
      'abacus abdomen abiding',
    );
    expect(warning.strength, BackupPassphraseStrength.fair);
    expect(warning.isWarning, isTrue);
    expect(warning.canExport, isTrue);
    expect(warning.isStrong, isFalse);

    final BackupPassphraseAnalysis strong = analyzeBackupPassphrase(
      'abacus abdomen abiding ablaze',
    );
    expect(strong.strength.score, greaterThanOrEqualTo(3));
    expect(strong.isStrong, isTrue);
    expect(strong.canExport, isTrue);

    final BackupPassphraseAnalysis mixed = analyzeBackupPassphrase(
      'Kaffee!Berg@2026',
    );
    expect(mixed.canExport, isTrue);
    expect(mixed.isStrong, isTrue);
  });

  test('generator creates 5-6 Diceware words and strong passphrases', () {
    final Random random = Random(42);
    final Set<String> words = backupDicewareWords.toSet();
    for (int i = 0; i < 20; i++) {
      final String phrase = generateBackupPassphrase(random: random);
      final List<String> parts = phrase.split(' ');
      expect(parts.length, inInclusiveRange(5, 6));
      expect(parts.every(words.contains), isTrue);
      final BackupPassphraseAnalysis analysis = analyzeBackupPassphrase(phrase);
      expect(analysis.canExport, isTrue);
      expect(analysis.isStrong, isTrue);
    }
    expect(
      generateBackupPassphrase(random: random, wordCount: 5).split(' '),
      hasLength(5),
    );
    expect(
      generateBackupPassphrase(random: random, wordCount: 6).split(' '),
      hasLength(6),
    );
    expect(
      () => generateBackupPassphrase(random: random, wordCount: 4),
      throwsArgumentError,
    );
    expect(backupDicewareWords, hasLength(7776));
  });
}
