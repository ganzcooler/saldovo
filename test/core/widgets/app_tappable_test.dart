import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/theme/app_colors.dart';
import 'package:saldovo/core/theme/app_tokens.dart';
import 'package:saldovo/core/widgets/app_tappable.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('has a 48 dp touch target, button semantics and focus ring', (
    WidgetTester tester,
  ) async {
    final FocusNode focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    int taps = 0;

    await pumpTestApp(
      tester,
      Center(
        child: AppTappable(
          focusNode: focusNode,
          semanticsLabel: 'Konto',
          onTap: () => taps++,
          child: const SizedBox(width: 20, height: 20),
        ),
      ),
    );

    final Size size = tester.getSize(find.byType(AppTappable));
    expect(size.width, greaterThanOrEqualTo(SaldovoSizes.minTouchTarget));
    expect(size.height, greaterThanOrEqualTo(SaldovoSizes.minTouchTarget));

    final SemanticsHandle handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byType(AppTappable)),
      isSemantics(label: 'Konto', isButton: true, hasTapAction: true),
    );
    handle.dispose();

    await tester.tap(find.byType(AppTappable));
    expect(taps, 1);

    DecoratedBox foregroundBox() {
      return tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(AppTappable),
              matching: find.byType(DecoratedBox),
            ),
          )
          .firstWhere(
            (DecoratedBox box) => box.position == DecorationPosition.foreground,
          );
    }

    expect((foregroundBox().decoration as BoxDecoration).border, isNull);

    focusNode.requestFocus();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    final BoxDecoration focusedDecoration =
        foregroundBox().decoration as BoxDecoration;
    final Border border = focusedDecoration.border! as Border;
    expect(border.top.width, SaldovoSizes.focusRingWidth);
    expect(border.top.color, SaldovoColors.light.focus);
  });
}
