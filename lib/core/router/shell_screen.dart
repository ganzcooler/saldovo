import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';
import '../widgets/saldovo_dock.dart';
import 'router.dart';
import 'shell_tab.dart';

/// Persistent shell around the three tabs (Start, Buchungen, Auswertungen).
///
/// Tabs keep their state via [StatefulShellRoute.indexedStack]. Capture and
/// More are pushed as root-level routes over this shell.
class ShellScreen extends StatelessWidget {
  const ShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final ShellTab currentTab = ShellTab.values[navigationShell.currentIndex];
    return Scaffold(
      body: ShellActiveTabScope(tab: currentTab, child: navigationShell),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          SaldovoSizes.dockInset,
          0,
          SaldovoSizes.dockInset,
          SaldovoSizes.dockInset,
        ),
        child: SaldovoDock(
          currentTab: currentTab,
          onSelectTab: (ShellTab tab) {
            final int index = tab.branchIndex;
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
