import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:saldovo/features/backup/data/backup_providers.dart';
import 'package:saldovo/features/backup/domain/backup_restore_models.dart';
import 'package:saldovo/features/backup/presentation/backup_create_screen.dart';
import 'package:saldovo/features/backup/presentation/backup_restore_screen.dart';

import '../../helpers/backup_fakes.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/restore_fakes.dart';

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<AppLocalizations> _pumpRestore(
  WidgetTester tester,
  FakeBackupRestoreService service, {
  double textScale = 1,
  List<Override> overrides = const <Override>[],
}) async {
  await pumpTestApp(
    tester,
    BackupRestoreScreen(service: service),
    textScale: textScale,
    overrides: overrides,
  );
  return _l10n();
}

Future<void> _pickToPreview(
  WidgetTester tester,
  FakeBackupRestoreService service,
) async {
  service.pickNext = fakePickedFile();
  await _tap(tester, find.byKey(const ValueKey<String>('restore-pick-button')));
  await tester.pumpAndSettle();
}

Future<void> _goToPassphrase(
  WidgetTester tester,
  FakeBackupRestoreService service,
) async {
  await _pickToPreview(tester, service);
  await _tap(
    tester,
    find.byKey(const ValueKey<String>('restore-preview-continue')),
  );
  await tester.pumpAndSettle();
}

Future<void> _goToConfirm(
  WidgetTester tester,
  FakeBackupRestoreService service, {
  String passphrase = 'correct horse battery staple',
}) async {
  await _goToPassphrase(tester, service);
  await tester.enterText(
    find.byKey(const ValueKey<String>('restore-passphrase-field')),
    passphrase,
  );
  await _tap(
    tester,
    find.byKey(const ValueKey<String>('restore-verify-button')),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('picker cancel is neutral and lost data is retrieved on start', (
    WidgetTester tester,
  ) async {
    final FakeBackupRestoreService service = FakeBackupRestoreService();
    final AppLocalizations l10n = await _pumpRestore(tester, service);
    await tester.pumpAndSettle();
    expect(service.lostCalls, 1);
    expect(find.text(l10n.restoreIntroDescription), findsOneWidget);

    service.pickNext = null;
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('restore-pick-button')),
    );
    await tester.pumpAndSettle();
    expect(service.pickCalls, 1);
    expect(find.text(l10n.restoreIntroDescription), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('restore-pick-error')),
      findsNothing,
    );
  });

  testWidgets(
    'plaintext preview shows metadata locally without financial data or counts',
    (WidgetTester tester) async {
      final FakeBackupRestoreService service = FakeBackupRestoreService();
      final AppLocalizations l10n = await _pumpRestore(tester, service);
      final DateTime createdAt = DateTime.utc(2026, 12, 15, 17, 30);
      service.preview = sampleHeaderPreview(
        createdAt: createdAt,
        appVersion: '2.3.4',
        buildNumber: 7,
        schemaVersion: 1,
        formatVersion: 1,
        kdfProfileLabel: 'low-end',
        kdfMemoryKiB: 32768,
        kdfIterations: 3,
        kdfParallelism: 1,
      );
      await _pickToPreview(tester, service);

      expect(find.text(l10n.restorePreviewHeading), findsOneWidget);
      expect(
        find.text(AppFormats.dateTime(createdAt.toLocal())),
        findsOneWidget,
      );
      expect(find.text('2.3.4'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(
        find.text(l10n.restoreKdfProfileValue('low-end', 32768, 3, 1)),
        findsOneWidget,
      );
      expect(find.textContaining('low-end'), findsOneWidget);
      expect(find.text(l10n.restoreCountAccounts), findsNothing);
      expect(find.text(l10n.restoreCountTransactions), findsNothing);
      expect(find.text('1.234,56'), findsNothing);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-preview-continue')),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.restorePassphraseHeading), findsOneWidget);
    },
  );

  testWidgets('header read error offers retry and choosing another file', (
    WidgetTester tester,
  ) async {
    final FakeBackupRestoreService service = FakeBackupRestoreService();
    final AppLocalizations l10n = await _pumpRestore(tester, service);
    service.previewError = const CryptoFailure(
      kind: CryptoFailureKind.fileTooLarge,
    );
    service.pickNext = fakePickedFile();
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('restore-pick-button')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('restore-pick-error')),
      findsOneWidget,
    );
    expect(find.text(l10n.errorCryptoFileTooLarge), findsOneWidget);

    service.previewError = null;
    service.pickNext = fakePickedFile();
    await _tap(tester, find.text(l10n.actionRetry));
    await tester.pumpAndSettle();
    expect(find.text(l10n.restorePreviewHeading), findsOneWidget);
  });

  testWidgets(
    'passphrase field is masked, has a visibility toggle, no confirmation, '
    'NFC-normalizes and does not trim',
    (WidgetTester tester) async {
      final FakeBackupRestoreService service = FakeBackupRestoreService();
      final AppLocalizations l10n = await _pumpRestore(tester, service);
      await _goToPassphrase(tester, service);

      expect(find.byType(TextField), findsOneWidget);
      final TextField field = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('restore-passphrase-field')),
      );
      expect(field.obscureText, isTrue);
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.autofillHints, contains(AutofillHints.password));
      expect(
        find.byKey(const ValueKey<String>('restore-passphrase-confirm-field')),
        findsNothing,
      );
      expect(find.text(l10n.restorePassphraseHint), findsWidgets);

      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-passphrase-visibility')),
      );
      await tester.pump();
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('restore-passphrase-field')),
            )
            .obscureText,
        isFalse,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-passphrase-field')),
        '  U\u0308berlegung!12  ',
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-verify-button')),
      );
      await tester.pumpAndSettle();
      expect(service.verifyPassphrases.single, '  Überlegung!12  ');
      expect(
        find.byKey(const ValueKey<String>('restore-confirm-title')),
        findsOneWidget,
      );
    },
  );

  testWidgets('empty passphrase is rejected inline without verification', (
    WidgetTester tester,
  ) async {
    final FakeBackupRestoreService service = FakeBackupRestoreService();
    final AppLocalizations l10n = await _pumpRestore(tester, service);
    await _goToPassphrase(tester, service);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('restore-verify-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupPassphraseRequired), findsOneWidget);
    expect(service.verifyCalls, 0);
  });

  testWidgets(
    'wrong passphrase shows the generic message and after three failures '
    'enforces 1 s, 2 s, ... backoff with visible countdown and disabled button',
    (WidgetTester tester) async {
      final FakeBackupRestoreService service = FakeBackupRestoreService()
        ..verifyError = const CryptoFailure(
          kind: CryptoFailureKind.wrongPassphrase,
        );
      final AppLocalizations l10n = await _pumpRestore(tester, service);
      await _goToPassphrase(tester, service);
      await tester.enterText(
        find.byKey(const ValueKey<String>('restore-passphrase-field')),
        'wrong passphrase',
      );

      Future<void> attempt() async {
        await _tap(
          tester,
          find.byKey(const ValueKey<String>('restore-verify-button')),
        );
        await tester.pumpAndSettle();
      }

      for (int i = 1; i <= 2; i++) {
        await attempt();
        expect(find.text(l10n.errorCryptoWrongPassphrase), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('restore-backoff-countdown')),
          findsNothing,
        );
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(const ValueKey<String>('restore-verify-button')),
              )
              .onPressed,
          isNotNull,
        );
      }

      // Third failure triggers the 1 s backoff.
      await attempt();
      expect(find.text(l10n.errorCryptoWrongPassphrase), findsOneWidget);
      expect(find.text(l10n.restoreBackoff(1)), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('restore-verify-button')),
            )
            .onPressed,
        isNull,
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('restore-backoff-countdown')),
        findsNothing,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('restore-verify-button')),
            )
            .onPressed,
        isNotNull,
      );

      // Fourth failure doubles to 2 s and counts down.
      await attempt();
      expect(find.text(l10n.restoreBackoff(2)), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text(l10n.restoreBackoff(1)), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('restore-verify-button')),
            )
            .onPressed,
        isNull,
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('restore-backoff-countdown')),
        findsNothing,
      );
      expect(service.verifyCalls, 4);
    },
  );

  testWidgets(
    'confirmation shows date, six counts, warning, optional backup-first and '
    'only destructive replace action',
    (WidgetTester tester) async {
      final FakeBackupRestoreService service = FakeBackupRestoreService()
        ..hasData = true;
      final AppLocalizations l10n = await _pumpRestore(tester, service);
      service.verifyPlan = sampleRestorePlan(
        preview: sampleHeaderPreview(
          createdAt: DateTime.utc(2026, 12, 22, 20, 15),
        ),
        counts: <String, int>{
          'accounts': 5,
          'categories': 24,
          'transactions': 12345,
          'budgets': 4,
          'recurringRules': 2,
          'importBatches': 3,
        },
      );
      await _goToConfirm(tester, service);

      expect(
        find.byKey(const ValueKey<String>('restore-confirm-title')),
        findsOneWidget,
      );
      expect(find.text(l10n.restoreConfirmWarning), findsOneWidget);
      expect(
        find.text(
          AppFormats.dateTime(DateTime.utc(2026, 12, 22, 20, 15).toLocal()),
        ),
        findsOneWidget,
      );
      for (final String label in <String>[
        l10n.restoreCountAccounts,
        l10n.restoreCountCategories,
        l10n.restoreCountTransactions,
        l10n.restoreCountBudgets,
        l10n.restoreCountRecurringRules,
        l10n.restoreCountImportBatches,
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('12.345'), findsOneWidget);
      expect(find.text(l10n.restoreReplaceAll), findsOneWidget);
      expect(find.text(l10n.restoreCreateBackupFirst), findsOneWidget);
      expect(find.text(l10n.restoreCancel), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('restore-replace-all-button')),
            )
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets('empty backup is a valid replace-all with zero counts and no '
      'backup-first action on a fresh database', (WidgetTester tester) async {
    final FakeBackupRestoreService service = FakeBackupRestoreService()
      ..hasData = false;
    final AppLocalizations l10n = await _pumpRestore(tester, service);
    service.verifyPlan = sampleRestorePlan(
      counts: <String, int>{
        'accounts': 0,
        'categories': 0,
        'transactions': 0,
        'budgets': 0,
        'recurringRules': 0,
        'importBatches': 0,
        'importProblems': 0,
        'importMappingTemplates': 0,
        'userPreferences': 0,
      },
    );
    await _goToConfirm(tester, service);
    expect(find.text('0'), findsNWidgets(6));
    expect(find.text(l10n.restoreCreateBackupFirst), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('restore-replace-all-button')),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets(
    'staging phase can be cancelled before swap without data change',
    (WidgetTester tester) async {
      final FakeBackupRestoreService service = FakeBackupRestoreService();
      final AppLocalizations l10n = await _pumpRestore(tester, service);
      await _goToConfirm(tester, service);
      service.executeGate = Completer<void>();
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-replace-all-button')),
      );
      await tester.pump();
      expect(find.text(l10n.restorePhaseStaging), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('restore-cancel-button')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-cancel-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('restore-confirm-title')),
        findsOneWidget,
      );
      expect(service.executeCalls, 1);
      expect(
        find.byKey(const ValueKey<String>('restore-execute-error')),
        findsNothing,
      );
    },
  );

  testWidgets('swap phase is blocking with no cancel action and ignores back', (
    WidgetTester tester,
  ) async {
    final FakeBackupRestoreService service = FakeBackupRestoreService()
      ..blockingPhase = RestorePhase.swapping
      ..blockingGate = Completer<void>();
    final AppLocalizations l10n = await _pumpRestore(tester, service);
    await _goToConfirm(tester, service);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('restore-replace-all-button')),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.restorePhaseSwapping), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('restore-cancel-button')),
      findsNothing,
    );
    expect(find.text(l10n.restoreSwapBlocking), findsOneWidget);
    await _tap(tester, find.byTooltip(l10n.actionBack));
    expect(find.text(l10n.restorePhaseSwapping), findsOneWidget);
    expect(find.byType(BackupRestoreScreen), findsOneWidget);
  });

  testWidgets('rollback failure opens the blocking emergency screen', (
    WidgetTester tester,
  ) async {
    final FakeBackupRestoreService service = FakeBackupRestoreService()
      ..executeError = const RestoreRollbackFailure();
    final AppLocalizations l10n = await _pumpRestore(tester, service);
    await _goToConfirm(tester, service);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('restore-replace-all-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.restoreEmergencyTitle), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('restore-emergency-retry')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('restore-emergency-restart')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('restore-emergency-diagnostics')),
      findsOneWidget,
    );
    expect(find.textContaining('RestoreRollbackFailure'), findsNothing);
  });

  testWidgets('execute error before swap returns to confirmation with retry '
      'and keeps replace action available', (WidgetTester tester) async {
    final FakeBackupRestoreService service = FakeBackupRestoreService()
      ..executeError = const StorageFailure(kind: StorageFailureKind.full);
    final AppLocalizations l10n = await _pumpRestore(tester, service);
    await _goToConfirm(tester, service);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('restore-replace-all-button')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('restore-execute-error')),
      findsOneWidget,
    );
    expect(find.text(l10n.restoreStorageFull), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('restore-replace-all-button')),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets(
    'existing data offers backup-first which opens the normal create flow and '
    'returns to the same confirmation',
    (WidgetTester tester) async {
      final FakeBackupRestoreService service = FakeBackupRestoreService()
        ..hasData = true
        ..verifyPlan = sampleRestorePlan(
          counts: <String, int>{
            'accounts': 5,
            'categories': 24,
            'transactions': 12345,
            'budgets': 4,
            'recurringRules': 2,
            'importBatches': 3,
          },
        );
      final BackupServiceHarness backup = BackupServiceHarness();
      final AppLocalizations l10n = await _pumpRestore(
        tester,
        service,
        overrides: <Override>[
          backupExportServiceProvider.overrideWithValue(backup.service),
        ],
      );
      await _goToConfirm(tester, service);
      await _tap(
        tester,
        find.byKey(const ValueKey<String>('restore-create-backup-first')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackupCreateScreen), findsOneWidget);

      await _tap(tester, find.byTooltip(l10n.actionBack));
      await tester.pumpAndSettle();
      expect(find.byType(BackupCreateScreen), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('restore-confirm-title')),
        findsOneWidget,
      );
      expect(find.text('12.345'), findsOneWidget);
    },
  );

  testWidgets('emergency screen blocks system back navigation', (
    WidgetTester tester,
  ) async {
    final FakeBackupRestoreService service = FakeBackupRestoreService()
      ..executeError = const RestoreRollbackFailure();
    final AppLocalizations l10n = await _pumpRestore(tester, service);
    await _goToConfirm(tester, service);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('restore-replace-all-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.restoreEmergencyTitle), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(l10n.restoreEmergencyTitle), findsOneWidget);
    expect(find.byType(BackupRestoreScreen), findsOneWidget);
  });
}
