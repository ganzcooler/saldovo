import 'dart:ui' show Locale;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/core/l10n/app_formats.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/widgets/error_banner.dart';
import 'package:saldovo/features/backup/data/backup_providers.dart';
import 'package:saldovo/features/backup/domain/backup_status_repository.dart';
import 'package:saldovo/features/settings/presentation/more_screen.dart';

import '../../helpers/backup_fakes.dart';
import '../../helpers/pump_app.dart';

class _FailingStatusRepository implements BackupStatusRepository {
  @override
  Future<DateTime?> readLastBackupAt() async {
    throw Exception('status unavailable');
  }

  @override
  Future<void> writeLastBackupAt(DateTime value) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('More shows no-backup state and explains Auto Backup is off', (
    WidgetTester tester,
  ) async {
    final FakeBackupStatusRepository status = FakeBackupStatusRepository();
    await pumpTestApp(
      tester,
      const MoreScreen(),
      overrides: <Override>[
        backupStatusRepositoryProvider.overrideWithValue(status),
      ],
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    expect(find.text(l10n.moreLastBackupNone), findsOneWidget);
    expect(find.text(l10n.moreAutoBackupDetail), findsOneWidget);
    expect(find.text(l10n.moreAutoBackupExplanation), findsOneWidget);
    final SemanticsHandle semantics = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel(
        '${l10n.moreAutoBackup}, ${l10n.moreAutoBackupDetail}, '
        '${l10n.moreAutoBackupExplanation}',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('More shows the persisted last backup timestamp locally', (
    WidgetTester tester,
  ) async {
    final DateTime stored = DateTime.utc(2026, 12, 25, 10, 15, 30);
    final FakeBackupStatusRepository status = FakeBackupStatusRepository()
      ..stored = stored;
    await pumpTestApp(
      tester,
      const MoreScreen(),
      overrides: <Override>[
        backupStatusRepositoryProvider.overrideWithValue(status),
      ],
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    expect(
      find.text(
        l10n.moreLastBackupValue(AppFormats.dateTime(stored.toLocal())),
      ),
      findsOneWidget,
    );
  });

  testWidgets('missing status data degrades to an em dash without a screen '
      'error', (WidgetTester tester) async {
    await pumpTestApp(
      tester,
      const MoreScreen(),
      overrides: <Override>[
        backupStatusRepositoryProvider.overrideWithValue(
          _FailingStatusRepository(),
        ),
      ],
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('de'),
    );
    final SemanticsHandle semantics = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel(
        '${l10n.moreLastBackup}, ${l10n.moreLastBackupUnavailable}',
      ),
      findsOneWidget,
    );
    expect(find.byType(ErrorBanner), findsNothing);
    semantics.dispose();
  });
}
