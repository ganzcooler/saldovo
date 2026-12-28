import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/widgets/app_screen_scaffold.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('screen scaffold focuses and announces its title', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpTestApp(
      tester,
      const AppScreenScaffold(title: 'Konten', child: SizedBox.shrink()),
    );
    await tester.pump();

    expect(
      tester.getSemantics(find.text('Konten')),
      isSemantics(label: 'Konten', isHeader: true, isFocused: true),
    );
    handle.dispose();
  });

  testWidgets('back action exposes a text label and button role', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpTestApp(
      tester,
      const AppScreenScaffold(
        title: 'Konten',
        showBackButton: true,
        child: SizedBox.shrink(),
      ),
    );
    await tester.pump();

    expect(
      tester.getSemantics(find.bySemanticsLabel('Zurück')),
      isSemantics(label: 'Zurück', isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });
}
