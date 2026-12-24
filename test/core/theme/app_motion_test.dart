import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/theme/app_motion.dart';
import 'package:saldovo/core/theme/app_theme.dart';

void main() {
  testWidgets('AppMotion reads system reduced motion and collapses durations', (
    WidgetTester tester,
  ) async {
    late bool reduced;
    late Duration duration;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (BuildContext context) {
              reduced = AppMotion.reduced(context);
              duration = AppMotion.duration(
                context,
                const Duration(milliseconds: 200),
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    expect(reduced, isTrue);
    expect(duration, Duration.zero);
  });

  testWidgets('page transitions become instant under reduced motion', (
    WidgetTester tester,
  ) async {
    late Widget transitioned;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (BuildContext context) {
              final PageRoute<void> route = MaterialPageRoute<void>(
                builder: (_) => const Text('Ziel'),
              );
              transitioned = const AppPageTransitionsBuilder().buildTransitions(
                route,
                context,
                const AlwaysStoppedAnimation<double>(0),
                const AlwaysStoppedAnimation<double>(0),
                const Text('Inhalt'),
              );
              return transitioned;
            },
          ),
        ),
      ),
    );
    expect(transitioned, isA<Text>());
    expect((transitioned as Text).data, 'Inhalt');
  });
}
