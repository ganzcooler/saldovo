import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/widgets/app_icon.dart';
import 'package:saldovo/core/widgets/empty_state.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('full empty state shows decorative icon, text and both actions', (
    WidgetTester tester,
  ) async {
    int primaryTaps = 0;
    int secondaryTaps = 0;
    await pumpTestApp(
      tester,
      EmptyState.full(
        icon: Icons.inbox_outlined,
        title: 'Noch keine Konten',
        description: 'Lege dein erstes Konto an.',
        primaryActionLabel: 'Konto anlegen',
        onPrimaryAction: () => primaryTaps++,
        secondaryActionLabel: 'Mehr erfahren',
        onSecondaryAction: () => secondaryTaps++,
      ),
    );

    expect(find.text('Noch keine Konten'), findsOneWidget);
    expect(find.text('Lege dein erstes Konto an.'), findsOneWidget);
    expect(find.byType(AppIcon), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppIcon),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );

    final SemanticsHandle handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.widgetWithText(FilledButton, 'Konto anlegen')),
      isSemantics(label: 'Konto anlegen', isButton: true),
    );
    expect(
      tester.getSemantics(find.widgetWithText(TextButton, 'Mehr erfahren')),
      isSemantics(label: 'Mehr erfahren', isButton: true),
    );
    handle.dispose();

    await tester.tap(find.text('Konto anlegen'));
    await tester.tap(find.text('Mehr erfahren'));
    expect(primaryTaps, 1);
    expect(secondaryTaps, 1);
  });

  testWidgets('hint variant never offers an action', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(
      tester,
      const EmptyState.hint(
        icon: Icons.info_outline,
        title: 'Keine Logeinträge',
        description: 'Hier erscheinen technische Meldungen.',
      ),
    );
    expect(find.text('Keine Logeinträge'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('compact variant renders inline without centered CTA layout', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(
      tester,
      Column(
        children: <Widget>[
          const EmptyState.compact(
            icon: Icons.receipt_long_outlined,
            title: 'Noch keine Buchungen',
            description: 'Buchungen auf diesem Konto erscheinen hier.',
          ),
          const SizedBox(height: 12),
          EmptyState.compact(
            title: 'Importverlauf',
            description: 'Noch keine Importe.',
            primaryActionLabel: 'CSV-Datei auswählen',
            onPrimaryAction: () {},
          ),
        ],
      ),
    );
    expect(find.text('Noch keine Buchungen'), findsOneWidget);
    expect(find.text('CSV-Datei auswählen'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
  });

  testWidgets('full empty state reflows at 200 % text scale', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(
      tester,
      EmptyState.full(
        icon: Icons.inbox_outlined,
        title: 'Noch keine Konten',
        description: 'Lege dein erstes Konto an, um Buchungen zu erfassen.',
        primaryActionLabel: 'Konto anlegen',
        onPrimaryAction: () {},
        secondaryActionLabel: 'Aus Backup wiederherstellen',
        onSecondaryAction: () {},
      ),
      textScale: 2,
      surfaceSize: const Size(320, 480),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Konto anlegen'), findsOneWidget);
  });
}
