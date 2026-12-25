import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';

/// Finds a bottom-dock tab by its semantic label.
Finder dockTab(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

/// Ensures [finder] is visible, taps it and settles animations.
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
