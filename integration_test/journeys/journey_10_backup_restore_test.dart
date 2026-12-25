import 'dart:io';

import 'package:drift/drift.dart' show QueryRow, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/backup/presentation/backup_create_screen.dart';
import 'package:saldovo/features/backup/presentation/backup_restore_screen.dart';
import 'package:saldovo/features/settings/presentation/more_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

import '../../test/helpers/database_fixture.dart';
import '../support/journey_harness.dart';

Finder _dock(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

Future<List<String>> _accountNames(JourneyHarness h) async {
  final List<QueryRow> rows = await h.dbOp(
    (AppDatabase db) => db.customSelect('SELECT name FROM accounts').get(),
  );
  return rows.map((QueryRow row) => row.read<String>('name')).toList();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 10 (smoke): create encrypted backup, reject wrong passphrase and '
    'corrupt file, then restore replaces all data with real crypto',
    (WidgetTester tester) async {
      const String passphrase = 'Kaffee!Berg@2026';
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        seed: (AppDatabase db) async {
          final DbFixture fx = DbFixture(db);
          await fx.addAccount(id: 'a', name: 'Girokonto');
          await fx.addCategory(id: 'food', name: 'Lebensmittel');
          await fx.addTransaction(
            id: 'tx-original',
            accountId: 'a',
            categoryId: 'food',
            amountCents: 1250,
            occurredAt: '2026-12-10T10:00',
            title: 'Wocheneinkauf',
          );
        },
      );

      // Create backup via the real Share-Sheet channel mock.
      await h.tap(_dock('Mehr'));
      await h.waitFor(find.byType(MoreScreen));
      await h.tap(find.text('Backup erstellen'));
      await h.waitFor(find.byType(BackupCreateScreen));
      await h.enterText(
        find.byKey(const ValueKey<String>('backup-passphrase-field')),
        passphrase,
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('backup-passphrase-confirm-field')),
        passphrase,
      );
      await h.waitFor(
        find.byKey(const ValueKey<String>('backup-strength-strong')),
      );
      await h.tap(find.byKey(const ValueKey<String>('backup-saved-checkbox')));
      await h.tap(find.byKey(const ValueKey<String>('backup-share-button')));
      await h.waitFor(
        find.byKey(const ValueKey<String>('backup-success-title')),
        timeout: const Duration(seconds: 90),
      );
      expect(h.sharedBackupBytes, hasLength(1));
      expect(h.sharedBackupBytes.single.length, greaterThan(256));
      expect(h.sharedMimeTypes.single, 'application/octet-stream');
      expect(h.sharedBackupNames.single, endsWith('.saldovo'));
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('last_backup_at'), isNotNull);

      await h.tap(find.byKey(const ValueKey<String>('backup-done-button')));
      await h.waitFor(find.byType(MoreScreen));

      // Mutate live data after the backup so replace-all is observable.
      await h.dbOp((AppDatabase db) {
        return DbFixture(db).addAccount(id: 'extra', name: 'NachBackup');
      });
      expect(await _accountNames(h), contains('NachBackup'));

      await h.tap(find.text('Backup wiederherstellen'));
      await h.waitFor(find.byType(BackupRestoreScreen));

      // Wrong passphrase: generic inline error, live data unchanged.
      h.queueSharedBackup();
      await h.tap(find.byKey(const ValueKey<String>('restore-pick-button')));
      await h.waitFor(
        find.byKey(const ValueKey<String>('restore-preview-continue')),
      );
      await h.tap(
        find.byKey(const ValueKey<String>('restore-preview-continue')),
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('restore-passphrase-field')),
        'Falsch Falsch Falsch 123',
      );
      await h.tap(find.byKey(const ValueKey<String>('restore-verify-button')));
      await h.waitFor(
        find.byKey(const ValueKey<String>('restore-verify-error')),
        timeout: const Duration(seconds: 90),
      );
      expect(find.textContaining('Passphrase falsch'), findsOneWidget);
      expect(await _accountNames(h), contains('NachBackup'));

      // Corrupt file: rejected at header parsing, live data unchanged.
      h.queuePickedFile(
        name: 'kaputt.saldovo',
        bytes: <int>[0, 1, 2, 3, 4, 5, 6, 7],
      );
      await h.tap(
        find.byKey(const ValueKey<String>('restore-passphrase-other-file')),
      );
      await h.waitFor(find.byKey(const ValueKey<String>('restore-pick-error')));
      expect(await _accountNames(h), contains('NachBackup'));

      // Correct file and passphrase: verify, confirm and replace all data.
      h.queueSharedBackup();
      await h.tap(find.byKey(const ValueKey<String>('restore-pick-button')));
      await h.waitFor(
        find.byKey(const ValueKey<String>('restore-preview-continue')),
      );
      await h.tap(
        find.byKey(const ValueKey<String>('restore-preview-continue')),
      );
      await h.enterText(
        find.byKey(const ValueKey<String>('restore-passphrase-field')),
        passphrase,
      );
      await h.tap(find.byKey(const ValueKey<String>('restore-verify-button')));
      await h.waitFor(
        find.byKey(const ValueKey<String>('restore-confirm-title')),
        timeout: const Duration(seconds: 90),
      );
      expect(
        find.byKey(const ValueKey<String>('restore-count-accounts')),
        findsOneWidget,
      );
      await h.tap(
        find.byKey(const ValueKey<String>('restore-replace-all-button')),
      );
      await h.waitFor(
        find.byKey(const ValueKey<String>('restore-success-title')),
        timeout: const Duration(seconds: 90),
      );

      expect(await _accountNames(h), <String>['Girokonto']);
      final QueryRow txCount = await h.dbOp(
        (AppDatabase db) => db
            .customSelect(
              'SELECT COUNT(*) AS c FROM transactions WHERE title = ?',
              variables: <Variable<Object>>[
                const Variable<String>('Wocheneinkauf'),
              ],
            )
            .getSingle(),
      );
      expect(txCount.read<int>('c'), 1);
      expect(
        File(p.join(h.supportDir.path, 'restore.journal')).existsSync(),
        isFalse,
      );
      expect(
        File(p.join(h.supportDir.path, 'saldovo.restore.sqlite')).existsSync(),
        isFalse,
      );
      expect(
        File(p.join(h.supportDir.path, 'saldovo.pre-restore.sqlite'))
            .existsSync(),
        isFalse,
      );

      await h.tap(find.byKey(const ValueKey<String>('restore-success-done')));
      await h.waitFor(find.byType(MoreScreen));
      expect(find.byType(StartScreen), findsNothing);
    },
  );
}
