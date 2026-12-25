import 'dart:async';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/app_info/app_info.dart';
import 'package:saldovo/core/app_info/app_info_providers.dart';
import 'package:saldovo/core/diagnostics/diagnostics_exporter.dart';
import 'package:saldovo/core/diagnostics/diagnostics_log_store.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/errors/error_messages.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/logging/app_logger.dart';
import 'package:saldovo/core/widgets/error_banner.dart';
import 'package:saldovo/features/settings/data/diagnostics_providers.dart';
import 'package:saldovo/features/settings/domain/diagnostics_counts.dart';
import 'package:saldovo/features/settings/presentation/diagnostics_screen.dart';

import '../../helpers/pump_app.dart';

class _FakeCountsReader implements DiagnosticsCountsReader {
  _FakeCountsReader();

  DiagnosticsCounts counts = const DiagnosticsCounts(
    accounts: 2,
    categories: 3,
    transactions: 4,
    budgets: 5,
    recurringRules: 6,
    importBatches: 7,
  );
  Object? error;
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<DiagnosticsCounts> read() async {
    calls++;
    final Completer<void>? pending = gate;
    if (pending != null) {
      await pending.future;
    }
    if (error != null) {
      throw error!;
    }
    return counts;
  }
}

class _FakeLogStore implements DiagnosticsLogStore {
  _FakeLogStore({this.entryCount = 0, this.lastErrorType});

  int entryCount;
  String? lastErrorType;
  Object? readError;
  Object? deleteError;
  Completer<void>? readGate;
  int readCalls = 0;
  int deleteCalls = 0;

  @override
  Future<DiagnosticsLogSummary> read() async {
    readCalls++;
    final Completer<void>? pending = readGate;
    if (pending != null) {
      await pending.future;
    }
    if (readError != null) {
      throw readError!;
    }
    return DiagnosticsLogSummary(
      entryCount: entryCount,
      files: entryCount == 0
          ? const <DiagnosticsLogFile>[]
          : <DiagnosticsLogFile>[
              const DiagnosticsLogFile(
                name: 'saldovo-0.log',
                content: 'technical lines',
              ),
            ],
      lastErrorType: lastErrorType,
    );
  }

  @override
  Future<void> deleteAll() async {
    deleteCalls++;
    if (deleteError != null) {
      throw deleteError!;
    }
    entryCount = 0;
    lastErrorType = null;
  }
}

class _FakeExporter implements DiagnosticsExporter {
  Object? error;
  int calls = 0;
  String? lastErrorType;

  @override
  Future<String> export({String? lastErrorType}) async {
    calls++;
    this.lastErrorType = lastErrorType;
    if (error != null) {
      throw error!;
    }
    return '/tmp/diagnostics.txt';
  }
}

class _ControllableAppInfoReader implements AppInfoReader {
  _ControllableAppInfoReader(this.info);

  AppInfo info;
  Object? error;
  Completer<void>? gate;

  @override
  Future<AppInfo> read() async {
    final Completer<void>? pending = gate;
    if (pending != null) {
      await pending.future;
    }
    if (error != null) {
      throw error!;
    }
    return info;
  }
}

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<Override> _overrides({
  required _FakeCountsReader counts,
  required _FakeLogStore logs,
  required _FakeExporter exporter,
  required AppInfoReader appInfo,
}) {
  return <Override>[
    diagnosticsCountsReaderProvider.overrideWithValue(counts),
    diagnosticsLogStoreProvider.overrideWithValue(logs),
    diagnosticsExporterProvider.overrideWithValue(exporter),
    appInfoReaderProvider.overrideWithValue(appInfo),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('empty logs show Keine Logeinträge and disable export/delete', (
    WidgetTester tester,
  ) async {
    final _FakeCountsReader counts = _FakeCountsReader();
    final _FakeLogStore logs = _FakeLogStore();
    final _FakeExporter exporter = _FakeExporter();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.2.3', buildNumber: 42),
    );
    await pumpTestApp(
      tester,
      const DiagnosticsScreen(),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();
    final SemanticsHandle semantics = tester.ensureSemantics();

    expect(find.text('Keine Logeinträge'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('diagnostics-export-button')),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.byKey(const ValueKey<String>('diagnostics-delete-button')),
          )
          .onPressed,
      isNull,
    );
    expect(exporter.calls, 0);
    expect(find.bySemanticsLabel('${l10n.moreVersion}, 1.2.3'), findsOneWidget);
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsBuildLabel}, 42'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsSchemaVersionLabel}, 1'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsLastErrorLabel}, —'),
      findsOneWidget,
    );
    expect(l10n.diagnosticsCountRecurringRules, 'Wiederkehrende Buchungen');
    for (final (String label, int value) in <(String, int)>[
      (l10n.diagnosticsCountAccounts, 2),
      (l10n.diagnosticsCountCategories, 3),
      (l10n.diagnosticsCountTransactions, 4),
      (l10n.diagnosticsCountBudgets, 5),
      (l10n.diagnosticsCountRecurringRules, 6),
      (l10n.diagnosticsCountImportBatches, 7),
    ]) {
      expect(
        find.bySemanticsLabel('$label, $value'),
        findsOneWidget,
        reason: label,
      );
    }
    semantics.dispose();
  });

  testWidgets('export is explicit and delete asks for confirmation then '
      'clears logs', (WidgetTester tester) async {
    final _FakeCountsReader counts = _FakeCountsReader();
    final _FakeLogStore logs = _FakeLogStore(
      entryCount: 3,
      lastErrorType: 'StorageFailure',
    );
    final _FakeExporter exporter = _FakeExporter();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.2.3', buildNumber: 42),
    );
    await pumpTestApp(
      tester,
      const DiagnosticsScreen(),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
    );
    await tester.pumpAndSettle();
    AppLogger('test')
        .error('test.event', error: Exception('Konto Geheim 123,45 €'));
    await tester.pump();
    final AppLocalizations l10n = await _l10n();
    final SemanticsHandle semantics = tester.ensureSemantics();

    expect(find.text('3 Logeinträge'), findsOneWidget);
    expect(find.textContaining('Geheim'), findsNothing);
    expect(find.textContaining('123,45'), findsNothing);
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsLastErrorLabel}, _Exception'),
      findsOneWidget,
    );

    final Finder exportButton = find.byKey(
      const ValueKey<String>('diagnostics-export-button'),
    );
    expect(tester.widget<FilledButton>(exportButton).onPressed, isNotNull);
    await _tap(tester, exportButton);
    expect(exporter.calls, 1);
    expect(exporter.lastErrorType, '_Exception');
    expect(exporter.lastErrorType, isNot(contains('Geheim')));
    expect(find.text(l10n.diagnosticsExported), findsOneWidget);

    final Finder deleteButton = find.byKey(
      const ValueKey<String>('diagnostics-delete-button'),
    );
    await _tap(tester, deleteButton);
    expect(find.text(l10n.diagnosticsDeleteDialogTitle), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('diagnostics-delete-cancel')),
    );
    expect(logs.deleteCalls, 0);
    expect(find.text('3 Logeinträge'), findsOneWidget);

    await _tap(tester, deleteButton);
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('diagnostics-delete-confirm')),
    );
    expect(logs.deleteCalls, 1);
    expect(find.text('Keine Logeinträge'), findsOneWidget);
    expect(tester.widget<FilledButton>(exportButton).onPressed, isNull);
    expect(tester.widget<OutlinedButton>(deleteButton).onPressed, isNull);
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsLastErrorLabel}, —'),
      findsOneWidget,
    );
    expect(find.text(l10n.diagnosticsLogsDeleted), findsOneWidget);
    expect(find.textContaining('Geheim'), findsNothing);
    semantics.dispose();
  });

  testWidgets('last error reacts to later errors and stores only the type', (
    WidgetTester tester,
  ) async {
    final _FakeCountsReader counts = _FakeCountsReader();
    final _FakeLogStore logs = _FakeLogStore(entryCount: 1);
    final _FakeExporter exporter = _FakeExporter();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.2.3', buildNumber: 42),
    );
    await pumpTestApp(
      tester,
      const DiagnosticsScreen(),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();
    final SemanticsHandle semantics = tester.ensureSemantics();

    AppLogger('test')
        .error('first', error: const FormatException('Konto Geheim 123,45 €'));
    await tester.pump();
    expect(
      find.bySemanticsLabel(
        '${l10n.diagnosticsLastErrorLabel}, FormatException',
      ),
      findsOneWidget,
    );
    AppLogger('test').warning('warning.only', error: StateError('ignored'));
    await tester.pump();
    expect(
      find.bySemanticsLabel(
        '${l10n.diagnosticsLastErrorLabel}, FormatException',
      ),
      findsOneWidget,
    );
    AppLogger('test').error(
      'second',
      error: const StorageFailure(kind: StorageFailureKind.full),
    );
    await tester.pump();
    expect(
      find.bySemanticsLabel(
        '${l10n.diagnosticsLastErrorLabel}, StorageFailure',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Geheim'), findsNothing);
    expect(find.textContaining('123,45'), findsNothing);
    semantics.dispose();
  });

  testWidgets('delete failure leaves logs untouched and retry completes it', (
    WidgetTester tester,
  ) async {
    final _FakeCountsReader counts = _FakeCountsReader();
    final _FakeLogStore logs = _FakeLogStore(entryCount: 3)
      ..deleteError = Exception('Konto Geheim 123,45 €');
    final _FakeExporter exporter = _FakeExporter();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.2.3', buildNumber: 42),
    );
    await pumpTestApp(
      tester,
      const DiagnosticsScreen(),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('diagnostics-delete-button')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey<String>('diagnostics-delete-confirm')),
    );
    expect(logs.deleteCalls, 1);
    expect(logs.entryCount, 3);
    expect(find.text('3 Logeinträge'), findsOneWidget);
    expect(find.byType(ErrorBanner), findsOneWidget);
    expect(find.text(appErrorMessage(Exception('x'), l10n)), findsOneWidget);
    expect(find.textContaining('Geheim'), findsNothing);
    expect(find.textContaining('123,45'), findsNothing);

    logs.deleteError = null;
    await _tap(tester, find.widgetWithText(TextButton, l10n.actionRetry));
    expect(logs.deleteCalls, 2);
    expect(find.text('Keine Logeinträge'), findsOneWidget);
    expect(find.byType(ErrorBanner), findsNothing);
  });

  testWidgets('export failure shows a persistent banner and retry', (
    WidgetTester tester,
  ) async {
    final _FakeCountsReader counts = _FakeCountsReader();
    final _FakeLogStore logs = _FakeLogStore(entryCount: 2);
    final _FakeExporter exporter = _FakeExporter()
      ..error = const StorageFailure();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.0.0', buildNumber: 1),
    );
    await pumpTestApp(
      tester,
      const DiagnosticsScreen(),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('diagnostics-export-button')),
    );
    expect(exporter.calls, 1);
    expect(
      find.text(appErrorMessage(const StorageFailure(), l10n)),
      findsOneWidget,
    );
    exporter.error = null;
    await _tap(tester, find.widgetWithText(TextButton, l10n.actionRetry));
    expect(exporter.calls, 2);
    expect(find.text(l10n.diagnosticsExported), findsOneWidget);
    expect(find.byType(ErrorBanner), findsNothing);
  });

  testWidgets('load error shows banner and retry while keeping values as — '
      'and does not auto-retry', (WidgetTester tester) async {
    final _FakeCountsReader counts = _FakeCountsReader()
      ..error = StateError('counts broken');
    final _FakeLogStore logs = _FakeLogStore()
      ..readError = StateError('logs broken');
    final _FakeExporter exporter = _FakeExporter();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.2.3', buildNumber: 42),
    );
    await pumpTestApp(
      tester,
      const DiagnosticsScreen(),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();
    final SemanticsHandle semantics = tester.ensureSemantics();

    expect(find.text(l10n.diagnosticsLoadError), findsOneWidget);
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsCountAccounts}, —'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('diagnostics-export-button')),
          )
          .onPressed,
      isNull,
    );
    expect(logs.readCalls, 1);

    await tester.pump(const Duration(seconds: 1));
    expect(counts.calls, 1);
    expect(logs.readCalls, 1);
    expect(find.text(l10n.diagnosticsLoadError), findsOneWidget);

    counts.error = null;
    logs.readError = null;
    await _tap(tester, find.widgetWithText(TextButton, l10n.actionRetry));
    expect(counts.calls, 2);
    expect(logs.readCalls, 2);
    expect(find.text(l10n.diagnosticsLoadError), findsNothing);
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsCountAccounts}, 2'),
      findsOneWidget,
    );
    expect(find.text('Keine Logeinträge'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('unavailable version degrades to — without blocking logs', (
    WidgetTester tester,
  ) async {
    final _FakeCountsReader counts = _FakeCountsReader();
    final _FakeLogStore logs = _FakeLogStore(entryCount: 1);
    final _FakeExporter exporter = _FakeExporter();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.2.3', buildNumber: 42),
    )..error = MissingPluginException('package info unavailable');
    await pumpTestApp(
      tester,
      const DiagnosticsScreen(),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();
    final SemanticsHandle semantics = tester.ensureSemantics();

    expect(find.bySemanticsLabel('${l10n.moreVersion}, —'), findsOneWidget);
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsBuildLabel}, —'),
      findsOneWidget,
    );
    expect(find.text('1 Logeintrag'), findsOneWidget);
    expect(find.byType(ErrorBanner), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('diagnostics-export-button')),
          )
          .onPressed,
      isNotNull,
    );
    semantics.dispose();
  });

  testWidgets('reopening Diagnose reads fresh counts and logs', (
    WidgetTester tester,
  ) async {
    final _FakeCountsReader counts = _FakeCountsReader();
    final _FakeLogStore logs = _FakeLogStore(entryCount: 3);
    final _FakeExporter exporter = _FakeExporter();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.2.3', buildNumber: 42),
    );
    final ValueNotifier<bool> open = ValueNotifier<bool>(true);
    addTearDown(open.dispose);
    await pumpTestApp(
      tester,
      ValueListenableBuilder<bool>(
        valueListenable: open,
        builder: (BuildContext context, bool value, Widget? child) =>
            value ? const DiagnosticsScreen() : const SizedBox.shrink(),
      ),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsCountAccounts}, 2'),
      findsOneWidget,
    );
    expect(find.text('3 Logeinträge'), findsOneWidget);
    expect(counts.calls, 1);
    expect(logs.readCalls, 1);

    open.value = false;
    await tester.pumpAndSettle();
    await tester.pump();
    counts.counts = const DiagnosticsCounts(
      accounts: 9,
      categories: 8,
      transactions: 7,
      budgets: 6,
      recurringRules: 5,
      importBatches: 4,
    );
    logs.entryCount = 1;

    open.value = true;
    await tester.pumpAndSettle();
    expect(counts.calls, 2);
    expect(logs.readCalls, 2);
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsCountAccounts}, 9'),
      findsOneWidget,
    );
    expect(find.text('1 Logeintrag'), findsOneWidget);
  });

  testWidgets('reflows at 200 % text on a narrow screen', (
    WidgetTester tester,
  ) async {
    final _FakeCountsReader counts = _FakeCountsReader();
    final _FakeLogStore logs = _FakeLogStore(entryCount: 3);
    final _FakeExporter exporter = _FakeExporter();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.2.3', buildNumber: 42),
    );
    await pumpTestApp(
      tester,
      const DiagnosticsScreen(),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
      textScale: 2,
      surfaceSize: const Size(320, 568),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final Finder deleteButton = find.byKey(
      const ValueKey<String>('diagnostics-delete-button'),
    );
    await tester.ensureVisible(deleteButton);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('3 Logeinträge'), findsOneWidget);
  });

  testWidgets('shows loading placeholders while diagnostics data loads', (
    WidgetTester tester,
  ) async {
    final _FakeCountsReader counts = _FakeCountsReader()
      ..gate = Completer<void>();
    final _FakeLogStore logs = _FakeLogStore(entryCount: 4)
      ..readGate = Completer<void>();
    final _FakeExporter exporter = _FakeExporter();
    final _ControllableAppInfoReader appInfo = _ControllableAppInfoReader(
      const AppInfo(version: '1.2.3', buildNumber: 42),
    )..gate = Completer<void>();
    await pumpTestApp(
      tester,
      const DiagnosticsScreen(),
      overrides: _overrides(
        counts: counts,
        logs: logs,
        exporter: exporter,
        appInfo: appInfo,
      ),
    );
    final SemanticsHandle semantics = tester.ensureSemantics();
    final AppLocalizations l10n = await _l10n();
    expect(find.bySemanticsLabel('${l10n.moreVersion}, —'), findsOneWidget);
    expect(
      find.bySemanticsLabel('${l10n.diagnosticsCountAccounts}, —'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(l10n.diagnosticsLogsLoading), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('diagnostics-export-button')),
          )
          .onPressed,
      isNull,
    );

    appInfo.gate!.complete();
    counts.gate!.complete();
    logs.readGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('4 Logeinträge'), findsOneWidget);
    expect(find.bySemanticsLabel('${l10n.moreVersion}, 1.2.3'), findsOneWidget);
    semantics.dispose();
  });
}
