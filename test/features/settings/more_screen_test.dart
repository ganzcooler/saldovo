import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/app_info/app_info.dart';
import 'package:saldovo/core/app_info/app_info_providers.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/widgets/app_tappable.dart';
import 'package:saldovo/core/widgets/error_banner.dart';
import 'package:saldovo/features/accounts/presentation/accounts_screen.dart';
import 'package:saldovo/features/backup/data/backup_providers.dart';
import 'package:saldovo/features/settings/presentation/more_entry.dart';

import '../../helpers/backup_fakes.dart';
import '../../helpers/router_app.dart';

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

class _PendingAppInfoReader implements AppInfoReader {
  _PendingAppInfoReader(this.completer);

  final Completer<AppInfo> completer;

  @override
  Future<AppInfo> read() => completer.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('More shows all groups, status rows, dynamic version/build and '
      '48 dp button rows', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final FakeBackupStatusRepository status = FakeBackupStatusRepository();
    final FakeAppInfoReader appInfo = FakeAppInfoReader(
      info: const AppInfo(version: '2.4.1', buildNumber: 77),
    );
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/more',
      overrides: <Override>[
        backupStatusRepositoryProvider.overrideWithValue(status),
        appInfoReaderProvider.overrideWithValue(appInfo),
      ],
    );
    final AppLocalizations l10n = await _l10n();

    for (final String group in <String>[
      l10n.moreGroupManage.toUpperCase(),
      l10n.moreGroupSecurity.toUpperCase(),
      l10n.moreGroupData.toUpperCase(),
      l10n.moreGroupAppearance.toUpperCase(),
      l10n.moreGroupAbout.toUpperCase(),
    ]) {
      expect(find.text(group), findsOneWidget);
    }
    expect(find.text('Saldovo'), findsOneWidget);
    expect(l10n.moreOpenSource, 'Open Source');
    expect(find.text('Open Source'), findsOneWidget);
    expect(find.text(l10n.moreVersionBuildValue('2.4.1', 77)), findsOneWidget);
    expect(find.text(l10n.moreLicenseValue), findsOneWidget);
    expect(find.text(l10n.moreLastBackupNone), findsOneWidget);
    expect(find.text(l10n.moreAutoBackupDetail), findsOneWidget);
    expect(find.text(l10n.moreAutoBackupExplanation), findsOneWidget);
    expect(find.text(l10n.moreColorSchemeValue), findsOneWidget);
    expect(find.byType(ErrorBanner), findsNothing);

    for (final MoreEntry entry in MoreEntry.values) {
      final String title = entry.title(l10n);
      expect(find.text(title), findsWidgets, reason: 'missing $entry');
      final String? detail = entry.detail(l10n);
      final String label = detail == null ? title : '$title, $detail';
      final Finder semanticsFinder = find.bySemanticsLabel(label);
      expect(semanticsFinder, findsOneWidget, reason: label);
      expect(
        tester.getSemantics(semanticsFinder),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }

    expect(
      find.bySemanticsLabel(
        '${l10n.moreVersion}, ${l10n.moreVersionBuildValue('2.4.1', 77)}',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${l10n.moreLastBackup}, ${l10n.moreLastBackupNone}',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${l10n.moreAutoBackup}, ${l10n.moreAutoBackupDetail}, '
        '${l10n.moreAutoBackupExplanation}',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${l10n.moreColorScheme}, ${l10n.moreColorSchemeValue}',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(l10n.appTitle), findsOneWidget);

    final Iterable<Element> tappables = find.byType(AppTappable).evaluate();
    expect(tappables.length, greaterThanOrEqualTo(MoreEntry.values.length));
    for (final Element element in tappables) {
      final Size size = tester.getSize(
        find.byElementPredicate((e) => e == element),
      );
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
    }
    semantics.dispose();
  });

  testWidgets('rows stay reachable while app info is still loading', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final FakeBackupStatusRepository status = FakeBackupStatusRepository();
    final Completer<AppInfo> pending = Completer<AppInfo>();
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/more',
      overrides: <Override>[
        backupStatusRepositoryProvider.overrideWithValue(status),
        appInfoReaderProvider.overrideWithValue(_PendingAppInfoReader(pending)),
      ],
    );
    final AppLocalizations l10n = await _l10n();
    expect(find.bySemanticsLabel('${l10n.moreVersion}, —'), findsOneWidget);
    expect(find.byType(ErrorBanner), findsNothing);
    await tester.tap(find.text(l10n.moreAccounts));
    await tester.pumpAndSettle();
    expect(find.byType(AccountsScreen), findsOneWidget);
    pending.complete(const AppInfo(version: '1.0.0', buildNumber: 1));
    semantics.dispose();
  });

  testWidgets('unavailable app info shows — and More stays usable', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final FakeBackupStatusRepository status = FakeBackupStatusRepository();
    final FakeAppInfoReader appInfo = FakeAppInfoReader()
      ..error = MissingPluginException('package info unavailable');
    await pumpRouterApp(
      tester,
      db,
      initialLocation: '/more',
      overrides: <Override>[
        backupStatusRepositoryProvider.overrideWithValue(status),
        appInfoReaderProvider.overrideWithValue(appInfo),
      ],
    );
    final AppLocalizations l10n = await _l10n();

    expect(find.bySemanticsLabel('${l10n.moreVersion}, —'), findsOneWidget);
    expect(find.byType(ErrorBanner), findsNothing);
    await tester.tap(find.text(l10n.moreAccounts));
    await tester.pumpAndSettle();
    expect(find.byType(AccountsScreen), findsOneWidget);
    semantics.dispose();
  });
}
