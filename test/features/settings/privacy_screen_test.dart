import 'dart:ui' show Locale, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/settings/presentation/privacy_screen.dart';

import '../../helpers/pump_app.dart';

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

void main() {
  testWidgets(
    'shows the offline German privacy content without external links',
    (WidgetTester tester) async {
      await pumpTestApp(tester, const PrivacyScreen());
      await tester.pumpAndSettle();
      final AppLocalizations l10n = await _l10n();
      expect(find.text(l10n.privacyIntro), findsOneWidget);
      for (final String text in <String>[
        l10n.privacyLocalTitle,
        l10n.privacyLocalBody,
        l10n.privacyTelemetryTitle,
        l10n.privacyTelemetryBody,
        l10n.privacyFlagSecureTitle,
        l10n.privacyFlagSecureBody,
        l10n.privacyBackupTitle,
        l10n.privacyBackupBody,
        l10n.privacyCloudTitle,
        l10n.privacyCloudBody,
        l10n.privacyOfflineNote,
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.textContaining('FLAG_SECURE'), findsWidgets);
      expect(find.textContaining('keine Telemetrie'), findsWidgets);
    },
  );

  testWidgets('scrolls and wraps long text at 200 % text scale', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(
      tester,
      const PrivacyScreen(),
      textScale: 2,
      surfaceSize: const Size(320, 568),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();
    await tester.ensureVisible(find.text(l10n.privacyOfflineNote));
    await tester.pumpAndSettle();
    expect(find.text(l10n.privacyOfflineNote), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
