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

  testWidgets('wide screen caps and centers the body at screenMaxWidth', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1024, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpTestApp(
      tester,
      const AppScreenScaffold(
        title: 'Konten',
        child: SizedBox(
          key: ValueKey<String>('scaffold-body'),
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
    final Finder body = find.byKey(const ValueKey<String>('scaffold-body'));
    expect(tester.getSize(body).width, 640);
    expect(tester.getSize(body).height, greaterThan(600));
    expect(tester.getCenter(body).dx, closeTo(512, 0.1));
  });

  testWidgets('phone-width screen keeps the body full width without overflow', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpTestApp(
      tester,
      const AppScreenScaffold(
        title: 'Konten',
        child: SizedBox(
          key: ValueKey<String>('scaffold-body'),
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
    final Finder body = find.byKey(const ValueKey<String>('scaffold-body'));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(body).width, 390);
    expect(tester.getSize(body).height, greaterThan(600));
  });
}
