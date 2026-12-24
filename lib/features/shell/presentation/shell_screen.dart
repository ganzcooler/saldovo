import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import 'widgets/saldovo_dock.dart';

/// Persistent shell around the three tabs (Start, Buchungen, Auswertungen).
///
/// Tabs keep their state via [StatefulShellRoute.indexedStack]. Capture and
/// More are pushed as root-level routes over this shell.
class ShellScreen extends StatelessWidget {
  const ShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: SaldovoDock(
          currentIndex: navigationShell.currentIndex,
          onSelectTab: (int index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          onCapture: () => const CaptureRoute().push<void>(context),
          onMore: () => const MoreRoute().push<void>(context),
        ),
      ),
    );
  }
}
