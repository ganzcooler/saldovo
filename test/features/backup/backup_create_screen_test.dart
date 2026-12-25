import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/errors/error_messages.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/backup/data/backup_export_service.dart';
import 'package:saldovo/features/backup/domain/backup_file_actions.dart';
import 'package:saldovo/features/backup/presentation/backup_create_screen.dart';

import '../../helpers/backup_fakes.dart';
import '../../helpers/pump_app.dart';

class _ScreenHarness {
  _ScreenHarness() {
    service = BackupExportService(
      snapshotReader: reader,
      cryptoEngine: engine,
      tempStore: tempStore,
      fileActions: actions,
      statusRepository: status,
      storagePreflight: preflight,
      appInfoReader: appInfo,
      clock: () => now,
    );
  }

  final FakeBackupSnapshotReader reader = FakeBackupSnapshotReader();
  final FakeBackupCryptoEngine engine = FakeBackupCryptoEngine();
  final FakeBackupTempStore tempStore = FakeBackupTempStore();
  final FakeBackupFileActions actions = FakeBackupFileActions();
  final FakeBackupStatusRepository status = FakeBackupStatusRepository();
  final FakeBackupStoragePreflight preflight = FakeBackupStoragePreflight();
  final FakeBackupAppInfoReader appInfo = FakeBackupAppInfoReader();
  DateTime now = DateTime.utc(2026, 12, 25, 10, 15, 30);
  late final BackupExportService service;
}

Future<AppLocalizations> _pumpScreen(
  WidgetTester tester,
  _ScreenHarness h, {
  double textScale = 1,
  Size? surfaceSize,
}) async {
  await pumpTestApp(
    tester,
    BackupCreateScreen(service: h.service),
    textScale: textScale,
    surfaceSize: surfaceSize,
  );
  return AppLocalizations.delegate.load(const Locale('de'));
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

Future<void> _fillValidForm(
  WidgetTester tester, {
  String passphrase = 'Correct horse battery staple',
}) async {
  await tester.enterText(
    find.byKey(const ValueKey<String>('backup-passphrase-field')),
    passphrase,
  );
  await tester.enterText(
    find.byKey(const ValueKey<String>('backup-passphrase-confirm-field')),
    passphrase,
  );
  await tester.pumpAndSettle();
  await _tapVisible(
    tester,
    find.byKey(const ValueKey<String>('backup-saved-checkbox')),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('shows masked fields, visibility toggles and disabled export '
      'until the form is valid', (WidgetTester tester) async {
    final _ScreenHarness h = _ScreenHarness();
    final AppLocalizations l10n = await _pumpScreen(tester, h);
    final TextField passphrase = tester.widget<TextField>(
      find.byKey(const ValueKey<String>('backup-passphrase-field')),
    );
    final TextField confirmation = tester.widget<TextField>(
      find.byKey(const ValueKey<String>('backup-passphrase-confirm-field')),
    );
    expect(passphrase.obscureText, isTrue);
    expect(passphrase.autocorrect, isFalse);
    expect(passphrase.enableSuggestions, isFalse);
    expect(confirmation.obscureText, isTrue);
    expect(find.text(l10n.backupPassphraseRecoveryHint), findsOneWidget);
    expect(find.text(l10n.backupPassphrasePinHint), findsOneWidget);
    expect(find.text(l10n.backupIncludeDeletedHint), findsOneWidget);

    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('backup-share-button')),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.byKey(const ValueKey<String>('backup-save-button')),
          )
          .onPressed,
      isNull,
    );

    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-passphrase-visibility')),
    );
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('backup-passphrase-field')),
          )
          .obscureText,
      isFalse,
    );
    expect(find.byTooltip(l10n.backupHidePassphrase), findsOneWidget);

    await _tapVisible(
      tester,
      find.byKey(
        const ValueKey<String>('backup-passphrase-confirm-visibility'),
      ),
    );
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.byKey(
              const ValueKey<String>('backup-passphrase-confirm-field'),
            ),
          )
          .obscureText,
      isFalse,
    );
  });

  testWidgets('validates length, max bytes, common passwords, strength, and '
      'confirmation inline without trimming', (WidgetTester tester) async {
    final _ScreenHarness h = _ScreenHarness();
    final AppLocalizations l10n = await _pumpScreen(tester, h);
    final Finder passphraseField = find.byKey(
      const ValueKey<String>('backup-passphrase-field'),
    );
    final Finder confirmField = find.byKey(
      const ValueKey<String>('backup-passphrase-confirm-field'),
    );

    await tester.enterText(passphraseField, 'short');
    await tester.pump();
    expect(find.text(l10n.backupPassphraseStrengthChecking), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupPassphraseTooShort), findsOneWidget);

    await tester.enterText(passphraseField, 'password12345');
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupPassphraseCommon), findsOneWidget);

    await tester.enterText(passphraseField, 'abacus abdomen');
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupPassphraseWeak), findsOneWidget);

    await tester.enterText(passphraseField, 'a' * 1025);
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupPassphraseTooLong), findsOneWidget);

    // Score 2 warns but allows export once confirmation and checkbox match.
    await tester.enterText(passphraseField, 'abacus abdomen abiding');
    await tester.enterText(confirmField, 'abacus abdomen abiding');
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupPassphraseStrengthFair), findsOneWidget);

    // Confirmation mismatch is inline and keeps export disabled.
    await tester.enterText(confirmField, 'different phrase');
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupPassphraseMismatch), findsOneWidget);

    // Strong score shows the green state.
    await tester.enterText(passphraseField, 'Kaffee!Berg@2026');
    await tester.enterText(confirmField, 'Kaffee!Berg@2026');
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupPassphraseStrengthStrong), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('backup-strength-strong')),
      findsOneWidget,
    );

    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-saved-checkbox')),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('backup-share-button')),
          )
          .onPressed,
      isNotNull,
    );

    // Leading/trailing spaces count; NFC normalization is applied on export.
    const String decomposed = '  U\u0308berlegung!12  ';
    await tester.enterText(passphraseField, decomposed);
    await tester.enterText(confirmField, '  Überlegung!12  ');
    await tester.pumpAndSettle();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-saved-checkbox')),
    );
    await tester.pumpAndSettle();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-share-button')),
    );
    await tester.pumpAndSettle();
    expect(h.engine.requests.single.passphrase, '  Überlegung!12  ');
  });

  testWidgets('generator shows a 5-6 word passphrase once, fills both fields '
      'and never copies it to the clipboard', (WidgetTester tester) async {
    final _ScreenHarness h = _ScreenHarness();
    final AppLocalizations l10n = await _pumpScreen(tester, h);
    final List<MethodCall> platformCalls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        platformCalls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-generate-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupGeneratedPassphraseTitle), findsOneWidget);
    expect(find.text(l10n.backupGeneratedPassphraseHint), findsOneWidget);
    final Text generated = tester.widget<Text>(
      find.byKey(const ValueKey<String>('backup-generated-passphrase')),
    );
    final List<String> words = generated.data!.split(' ');
    expect(words.length, inInclusiveRange(5, 6));
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('backup-passphrase-field')),
          )
          .controller!
          .text,
      generated.data,
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(
              const ValueKey<String>('backup-passphrase-confirm-field'),
            ),
          )
          .controller!
          .text,
      generated.data,
    );
    expect(find.text(l10n.backupPassphraseStrengthStrong), findsOneWidget);
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey<String>('backup-saved-checkbox')),
          )
          .value,
      isFalse,
    );
    expect(
      platformCalls.where(
        (MethodCall call) => call.method == 'Clipboard.setData',
      ),
      isEmpty,
    );

    // Editing the passphrase hides the one-time generated card.
    await tester.enterText(
      find.byKey(const ValueKey<String>('backup-passphrase-field')),
      'Manual Passphrase 2026',
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('backup-generated-passphrase')),
      findsNothing,
    );
  });

  testWidgets('shows both export phases, allows cancel before Share/SAF and '
      'treats share cancellation as neutral with inputs kept', (
    WidgetTester tester,
  ) async {
    final _ScreenHarness h = _ScreenHarness();
    final AppLocalizations l10n = await _pumpScreen(tester, h);
    await _fillValidForm(tester);

    h.engine.gate = Completer<void>();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-share-button')),
    );
    await tester.pump();
    expect(find.text(l10n.backupPhaseEncrypting), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('backup-cancel-export')),
      findsOneWidget,
    );
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-cancel-export')),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupPhaseEncrypting), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('backup-export-error')),
      findsNothing,
    );
    expect(h.status.writes, 0);
    expect(h.tempStore.written, isEmpty);
    expect(
      find.byKey(const ValueKey<String>('backup-share-button')),
      findsOneWidget,
    );

    // Prepare phase and cancellation in Share-Sheet is neutral.
    h.engine.gate = null;
    h.tempStore.writeGate = Completer<void>();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-share-button')),
    );
    await tester.pump();
    expect(find.text(l10n.backupPhasePreparingFile), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('backup-cancel-export')),
      findsOneWidget,
    );
    h.tempStore.writeGate!.complete();
    h.tempStore.writeGate = null;
    h.actions.shareOutcomes.add(BackupFileOutcome.cancelled);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('backup-success-title')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('backup-export-error')),
      findsNothing,
    );
    expect(h.status.writes, 0);
    expect(h.tempStore.deleted, isNotEmpty);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('backup-passphrase-field')),
          )
          .controller!
          .text,
      'Correct horse battery staple',
    );
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey<String>('backup-saved-checkbox')),
          )
          .value,
      isTrue,
    );
  });

  testWidgets('success shows local time and file name and sets last backup; '
      'SAF save works and hides cancel during the system surface', (
    WidgetTester tester,
  ) async {
    final _ScreenHarness h = _ScreenHarness();
    final AppLocalizations l10n = await _pumpScreen(tester, h);
    await _fillValidForm(tester);

    h.actions.saveGate = Completer<void>();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-save-button')),
    );
    await tester.pump();
    await tester.pump();
    expect(h.actions.savedPaths, hasLength(1));
    expect(
      find.byKey(const ValueKey<String>('backup-cancel-export')),
      findsNothing,
    );
    h.actions.saveGate!.complete();
    await tester.pumpAndSettle();

    expect(find.text(l10n.backupSuccessTitle), findsOneWidget);
    expect(
      find.text(
        l10n.backupSuccessLastBackup(AppFormats.dateTime(h.now.toLocal())),
      ),
      findsOneWidget,
    );
    expect(
      find.text(l10n.backupSuccessFileName(h.engine.fileName)),
      findsOneWidget,
    );
    expect(h.status.writes, 1);
    expect(h.status.stored, h.now);
    expect(h.tempStore.deleted, hasLength(1));

    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('backup-done-button')),
    );
    await tester.pump();
  });

  testWidgets(
    'preflight and encryption failures show retry banner and recover; '
    'failed file action cleans the temp file',
    (WidgetTester tester) async {
      final _ScreenHarness h = _ScreenHarness()..preflight.allowed = false;
      final AppLocalizations l10n = await _pumpScreen(tester, h);
      await _fillValidForm(tester);

      await _tapVisible(
        tester,
        find.byKey(const ValueKey<String>('backup-share-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          appErrorMessage(
            const StorageFailure(kind: StorageFailureKind.full),
            l10n,
          ),
        ),
        findsOneWidget,
      );
      expect(h.engine.calls, 0);
      expect(h.status.writes, 0);

      h.preflight.allowed = true;
      h.actions.shareError = Exception('share failed');
      await _tapVisible(tester, find.text(l10n.actionRetry));
      await tester.pumpAndSettle();
      expect(h.engine.calls, 1);
      expect(
        find.text(appErrorMessage(const StorageFailure(), l10n)),
        findsOneWidget,
      );
      expect(h.tempStore.deleted, hasLength(1));
      expect(h.status.writes, 0);

      h.actions.shareError = null;
      await _tapVisible(tester, find.text(l10n.actionRetry));
      await tester.pumpAndSettle();
      expect(h.engine.calls, 2);
      expect(
        find.byKey(const ValueKey<String>('backup-success-title')),
        findsOneWidget,
      );
      expect(h.status.writes, 1);
      expect(
        find.byKey(const ValueKey<String>('backup-export-error')),
        findsNothing,
      );
    },
  );

  testWidgets('passphrase screen reflows at 200 % text without clipping', (
    WidgetTester tester,
  ) async {
    final _ScreenHarness h = _ScreenHarness();
    final AppLocalizations l10n = await _pumpScreen(
      tester,
      h,
      textScale: 2.0,
      surfaceSize: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
    expect(find.text(l10n.backupPassphraseRecoveryHint), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('backup-share-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.backupShare), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
