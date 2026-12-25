import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/widgets/app_icon_action.dart';
import 'package:saldovo/core/widgets/app_inline_error.dart';
import 'package:saldovo/core/widgets/app_modal.dart';
import 'package:saldovo/core/widgets/app_unexpected_error_view.dart';
import 'package:saldovo/core/widgets/screen_error_state.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets(
    'error hierarchy components expose live regions, headers and retry roles',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      int retries = 0;
      await pumpTestApp(
        tester,
        Column(
          children: <Widget>[
            const AppInlineError(message: 'Betrag fehlt.'),
            Expanded(
              child: ScreenErrorState(
                title: 'Buchungen konnten nicht geladen werden.',
                description: 'Bitte versuche es erneut.',
                onRetry: () => retries++,
              ),
            ),
          ],
        ),
      );
      expect(
        tester.getSemantics(find.text('Betrag fehlt.')),
        isSemantics(label: 'Betrag fehlt.'),
      );
      expect(
        tester.getSemantics(find.byType(AppInlineError)),
        isSemantics(isLiveRegion: true),
      );
      expect(
        tester.getSemantics(
          find.text('Buchungen konnten nicht geladen werden.'),
        ),
        isSemantics(
          label: 'Buchungen konnten nicht geladen werden.',
          isHeader: true,
        ),
      );
      expect(
        tester.getSemantics(find.byType(ScreenErrorState)),
        isSemantics(isLiveRegion: true),
      );
      expect(
        tester.getSemantics(
          find.widgetWithText(FilledButton, 'Erneut versuchen'),
        ),
        isSemantics(
          label: 'Erneut versuchen',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Erneut versuchen'));
      expect(retries, 1);
      semantics.dispose();
    },
  );

  testWidgets('unexpected error fallback is generic, live and offers actions', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    int retries = 0;
    int home = 0;
    await pumpTestApp(
      tester,
      AppUnexpectedErrorView(onRetry: () => retries++, onGoHome: () => home++),
    );
    expect(find.text(AppUnexpectedErrorView.fallbackMessage), findsOneWidget);
    expect(
      tester.getSemantics(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics && (widget.properties.liveRegion ?? false),
        ),
      ),
      isSemantics(isLiveRegion: true),
    );
    expect(
      tester.getSemantics(
        find.widgetWithText(FilledButton, 'Erneut versuchen'),
      ),
      isSemantics(
        label: 'Erneut versuchen',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.widgetWithText(TextButton, 'Zur Startseite')),
      isSemantics(label: 'Zur Startseite', isButton: true),
    );
    await tester.tap(find.text('Erneut versuchen'));
    await tester.tap(find.text('Zur Startseite'));
    expect(retries, 1);
    expect(home, 1);
    semantics.dispose();
  });

  testWidgets('icon actions, switches and checkboxes report role and state', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    int taps = 0;
    await pumpTestApp(
      tester,
      Scaffold(
        body: Column(
          children: <Widget>[
            AppIconAction(
              icon: Icons.add,
              label: 'Konto anlegen',
              onPressed: () => taps++,
            ),
            const Switch(value: true, onChanged: null),
            CheckboxListTile(
              value: true,
              onChanged: (_) {},
              title: const Text('Passphrase gesichert'),
            ),
          ],
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byType(AppIconAction)),
      isSemantics(label: 'Konto anlegen', isButton: true, hasTapAction: true),
    );
    await tester.tap(find.byType(AppIconAction));
    expect(taps, 1);

    expect(
      tester.getSemantics(find.byType(Switch)),
      isSemantics(hasToggledState: true, isToggled: true),
    );
    expect(
      tester.getSemantics(find.byType(CheckboxListTile)),
      isSemantics(
        label: 'Passphrase gesichert',
        hasCheckedState: true,
        isChecked: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('dialog Escape closes and focus returns to the trigger', (
    WidgetTester tester,
  ) async {
    final FocusNode triggerFocus = FocusNode();
    addTearDown(triggerFocus.dispose);
    await pumpTestApp(
      tester,
      Scaffold(
        body: Builder(
          builder: (BuildContext context) {
            return TextButton(
              focusNode: triggerFocus,
              onPressed: () {
                triggerFocus.requestFocus();
                showAppDialog<void>(
                  context: context,
                  title: 'Dialogtitel',
                  content: const Text('Dialoginhalt'),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Schließen'),
                    ),
                  ],
                );
              },
              child: const Text('Öffnen'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Öffnen'));
    await tester.pumpAndSettle();
    expect(find.byType(AppDialog), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byElementPredicate(
          (Element element) =>
              element == FocusManager.instance.primaryFocus?.context,
        ),
        matching: find.byType(AppDialog),
      ),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AppDialog), findsNothing);
    expect(triggerFocus.hasFocus, isTrue);
  });

  testWidgets('sheet Escape closes and focus returns to the trigger', (
    WidgetTester tester,
  ) async {
    final FocusNode triggerFocus = FocusNode();
    addTearDown(triggerFocus.dispose);
    await pumpTestApp(
      tester,
      Scaffold(
        body: Builder(
          builder: (BuildContext context) {
            return TextButton(
              focusNode: triggerFocus,
              onPressed: () {
                showAppSheet<void>(
                  context: context,
                  title: 'Sheettitel',
                  returnFocusTo: triggerFocus,
                  child: const Text('Sheetinhalt'),
                );
              },
              child: const Text('Sheet öffnen'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Sheet öffnen'));
    await tester.pumpAndSettle();
    expect(find.byType(AppSheet), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AppSheet), findsNothing);
    expect(triggerFocus.hasFocus, isTrue);
  });
}
