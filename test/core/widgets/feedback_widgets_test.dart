import 'dart:ui' show SemanticsRole;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/theme/app_colors.dart';
import 'package:saldovo/core/widgets/app_progress.dart';
import 'package:saldovo/core/widgets/delayed_skeleton.dart';
import 'package:saldovo/core/widgets/error_banner.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('DelayedSkeleton', () {
    testWidgets('appears only after about 150 ms and stays silent', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(
        tester,
        const DelayedSkeleton(
          child: Column(children: <Widget>[SkeletonRow(), SkeletonRow()]),
        ),
      );

      expect(find.byType(SkeletonRow), findsNothing);
      await tester.pump(const Duration(milliseconds: 149));
      expect(find.byType(SkeletonRow), findsNothing);

      await tester.pump(const Duration(milliseconds: 2));
      expect(find.byType(SkeletonRow), findsNWidgets(2));
      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.byType(ExcludeSemantics), findsNWidgets(2));

      final SemanticsHandle handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
      handle.dispose();
    });

    testWidgets('is static with reduced motion (no ticker)', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(
        tester,
        const DelayedSkeleton(delay: Duration.zero, child: SkeletonRow()),
        disableAnimations: true,
      );
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.byType(SkeletonRow), findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
      final SkeletonBox box = tester.widget<SkeletonBox>(
        find.byType(SkeletonBox).first,
      );
      expect(box.height, isPositive);
    });
  });

  group('ErrorBanner', () {
    testWidgets('is persistent, live-announced and retries', (
      WidgetTester tester,
    ) async {
      int retries = 0;
      await pumpTestApp(
        tester,
        ErrorBanner(
          message: 'Speichern fehlgeschlagen.',
          onRetry: () => retries++,
        ),
      );

      final SemanticsHandle handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.byType(ErrorBanner)),
        isSemantics(isLiveRegion: true),
      );
      expect(
        tester.getSemantics(
          find.widgetWithText(TextButton, 'Erneut versuchen'),
        ),
        isSemantics(label: 'Erneut versuchen', isButton: true),
      );
      handle.dispose();

      expect(find.text('Speichern fehlgeschlagen.'), findsOneWidget);
      await tester.tap(find.text('Erneut versuchen'));
      expect(retries, 1);
      expect(find.text('Speichern fehlgeschlagen.'), findsOneWidget);
    });

    testWidgets('hides retry when no callback is given', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(
        tester,
        const ErrorBanner(message: 'Fehler', onRetry: null),
      );
      expect(find.byType(TextButton), findsNothing);
    });
  });

  group('AppProgress', () {
    testWidgets('shows phase, value and progress semantics', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(
        tester,
        const AppProgress(
          phase: 'Zeilen werden geprüft…',
          detail: '12 von 40',
          value: 0.3,
        ),
      );
      expect(find.text('Zeilen werden geprüft…'), findsOneWidget);
      expect(find.text('12 von 40'), findsOneWidget);
      expect(find.text('30 %'), findsOneWidget);

      final SemanticsHandle handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.byType(AppProgress)),
        isSemantics(
          label: 'Zeilen werden geprüft…, 12 von 40',
          value: '30 %',
          role: SemanticsRole.progressBar,
          isLiveRegion: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('indeterminate progress has no numeric value', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(tester, const AppProgress(phase: 'Verschlüsseln…'));
      expect(find.text('Verschlüsseln…'), findsOneWidget);
      final LinearProgressIndicator indicator = tester
          .widget<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          );
      expect(indicator.value, isNull);

      final SemanticsHandle handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.byType(AppProgress)),
        isSemantics(
          label: 'Verschlüsseln…',
          role: SemanticsRole.loadingSpinner,
        ),
      );
      handle.dispose();
    });

    testWidgets('uses token colours', (WidgetTester tester) async {
      await pumpTestApp(tester, const AppProgress(phase: 'Lädt', value: 0.5));
      final LinearProgressIndicator indicator = tester
          .widget<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          );
      expect(indicator.color, SaldovoColors.light.primary);
      expect(indicator.backgroundColor, SaldovoColors.light.surface2);
    });
  });
}
