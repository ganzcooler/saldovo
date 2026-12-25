import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/widgets/saldovo_dock.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_controller.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_screen.dart';
import 'package:saldovo/features/app_lock/presentation/app_lock_settings_screen.dart';
import 'package:saldovo/features/settings/presentation/more_screen.dart';
import 'package:saldovo/features/start/presentation/start_screen.dart';

import '../../test/helpers/database_fixture.dart';
import '../support/journey_harness.dart';

Finder _dock(String label) => find.descendant(
  of: find.byType(SaldovoDock),
  matching: find.bySemanticsLabel(label),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'journey 12: enable App Lock, configure timeout, lock on resume after the '
    'timeout, stay neutral and unlock with device authentication',
    (WidgetTester tester) async {
      final JourneyClock clock = JourneyClock(DateTime(2026, 12, 25, 12));
      final JourneyHarness h = await JourneyHarness.start(
        tester,
        overrides: <Override>[
          appLockClockProvider.overrideWithValue(() => clock.now),
        ],
        seed: (AppDatabase db) async {
          final DbFixture fx = DbFixture(db);
          await fx.addAccount(id: 'a', name: 'Girokonto');
        },
      );

      await h.tap(_dock('Mehr'));
      await h.waitFor(find.byType(MoreScreen));
      await h.tap(find.text('App-Sperre'));
      await h.waitFor(find.byType(AppLockSettingsScreen));
      await h.waitFor(find.byKey(const ValueKey<String>('app-lock-switch')));
      // Wait until the availability check enabled the switch.
      for (int i = 0; i < 50; i++) {
        final Switch toggle = tester.widget<Switch>(
          find.byKey(const ValueKey<String>('app-lock-switch')),
        );
        if (toggle.onChanged != null) {
          break;
        }
        await h.pump(cycles: 1);
      }

      await h.tap(find.byKey(const ValueKey<String>('app-lock-switch')));
      await h.waitFor(find.byKey(const ValueKey<String>('app-lock-timeout')));
      expect(
        tester
            .widget<Switch>(
              find.byKey(const ValueKey<String>('app-lock-switch')),
            )
            .value,
        isTrue,
      );

      await h.tap(find.text('30 s'));
      await h.pump();
      SharedPreferences preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('app_lock_enabled'), isTrue);
      expect(preferences.getInt('app_lock_timeout_seconds'), 30);

      // Brief background stay below the timeout stays unlocked.
      await h.lifecycle(AppLifecycleState.paused);
      clock.advance(const Duration(seconds: 10));
      await h.lifecycle(AppLifecycleState.resumed);
      expect(find.byType(AppLockScreen), findsNothing);

      // Exceeding the timeout locks; cancel keeps the neutral lock screen.
      await h.lifecycle(AppLifecycleState.paused);
      clock.advance(const Duration(seconds: 31));
      h.authOutcomes.add(JourneyAuthOutcome.cancel);
      await h.lifecycle(AppLifecycleState.resumed);
      await h.waitFor(find.byType(AppLockScreen));
      expect(find.text('Girokonto'), findsNothing);
      expect(find.textContaining('€'), findsNothing);

      // Successful device authentication unlocks again.
      await h.tap(find.byKey(const ValueKey<String>('app-lock-unlock-button')));
      await h.waitForGone(find.byType(AppLockScreen));
      if (find.byType(AppLockSettingsScreen).evaluate().isNotEmpty) {
        await h.tap(find.byTooltip('Zurück'));
        await h.waitFor(find.byType(MoreScreen));
        await h.tap(find.byTooltip('Zurück'));
        await h.waitFor(find.byType(StartScreen));
      }
      expect(find.byType(StartScreen), findsOneWidget);

      // Unlock resets the pause timestamp: a short background stay is safe.
      await h.lifecycle(AppLifecycleState.paused);
      clock.advance(const Duration(seconds: 10));
      await h.lifecycle(AppLifecycleState.resumed);
      expect(find.byType(AppLockScreen), findsNothing);
      expect(find.byType(StartScreen), findsOneWidget);
      preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('app_lock_enabled'), isTrue);
    },
  );
}
