import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/widgets/app_modal.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('dialog focuses its title and returns focus to the trigger', (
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
    expect(find.text('Dialogtitel'), findsOneWidget);
    expect(find.text('Dialoginhalt'), findsOneWidget);

    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    expect(focused, isNotNull);
    expect(
      find.ancestor(
        of: find.byElementPredicate((Element element) => element == focused),
        matching: find.byType(AppDialog),
      ),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AppDialog), findsNothing);
    expect(triggerFocus.hasFocus, isTrue);
  });

  testWidgets('sheet focuses its title and returns focus to the trigger', (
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
                  child: const Text('Sheetinhalt'),
                  returnFocusTo: triggerFocus,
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
    expect(find.text('Sheettitel'), findsOneWidget);

    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    expect(focused, isNotNull);
    expect(
      find.ancestor(
        of: find.byElementPredicate((Element element) => element == focused),
        matching: find.byType(AppSheet),
      ),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AppSheet), findsNothing);
    expect(triggerFocus.hasFocus, isTrue);
  });

  testWidgets('reduced motion opens dialogs without a transition delay', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(
      tester,
      Scaffold(
        body: Builder(
          builder: (BuildContext context) {
            return TextButton(
              onPressed: () => showAppDialog<void>(
                context: context,
                title: 'Sofort',
                content: const SizedBox.shrink(),
                actions: <Widget>[],
              ),
              child: const Text('Öffnen'),
            );
          },
        ),
      ),
      disableAnimations: true,
    );

    await tester.tap(find.text('Öffnen'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(AppDialog), findsOneWidget);
    expect(find.text('Sofort'), findsOneWidget);
  });
}
