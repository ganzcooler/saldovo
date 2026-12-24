import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:saldovo/app/app.dart';
import 'package:saldovo/features/onboarding/presentation/onboarding_welcome_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app finishes onboarding and navigates tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: SaldovoApp()));
    await tester.pumpAndSettle();

    if (find.byType(OnboardingWelcomeScreen).evaluate().isNotEmpty) {
      final Finder skip = find.text('Überspringen');
      await tester.ensureVisible(skip);
      await tester.pumpAndSettle();
      await tester.tap(skip);
      await tester.pumpAndSettle();
    }

    expect(find.byType(StartScreen), findsOneWidget);

    await tester.tap(find.text('Buchungen').first);
    await tester.pumpAndSettle();
    expect(find.text('Noch keine Buchungen'), findsOneWidget);

    await tester.tap(find.text('Erfassen').first);
    await tester.pumpAndSettle();
    expect(find.text('Erfassen'), findsWidgets);
  });
}
