import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../router/shell_tab.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_icon.dart';
import 'app_tappable.dart';

/// Five-slot bottom dock: Start · Buchungen · Erfassen (FAB) · Auswertungen · Mehr.
class SaldovoDock extends StatelessWidget {
  const SaldovoDock({
    super.key,
    required this.currentTab,
    required this.onSelectTab,
    required this.onCapture,
    required this.onMore,
  });

  final ShellTab currentTab;
  final ValueChanged<ShellTab> onSelectTab;
  final VoidCallback onCapture;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.navLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.nav,
          borderRadius: BorderRadius.circular(SaldovoRadii.dock),
          border: Border.all(color: colors.line),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colors.shadow,
              blurRadius: SaldovoSizes.dockShadowBlur,
              offset: const Offset(0, SaldovoSizes.dockShadowOffsetY),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(SaldovoRadii.dock),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SaldovoSizes.dockHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.all(SaldovoSizes.dockPadding),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _DockTab(
                      icon: Icons.home_outlined,
                      label: l10n.tabStart,
                      selected: currentTab == ShellTab.start,
                      onTap: () => onSelectTab(ShellTab.start),
                    ),
                  ),
                  Expanded(
                    child: _DockTab(
                      icon: Icons.receipt_long_outlined,
                      label: l10n.tabTransactions,
                      selected: currentTab == ShellTab.transactions,
                      onTap: () => onSelectTab(ShellTab.transactions),
                    ),
                  ),
                  Expanded(
                    child: _CaptureFab(
                      label: l10n.tabCapture,
                      semanticsLabel: l10n.captureSemanticsLabel,
                      onTap: onCapture,
                    ),
                  ),
                  Expanded(
                    child: _DockTab(
                      icon: Icons.bar_chart_outlined,
                      label: l10n.tabReports,
                      selected: currentTab == ShellTab.reports,
                      onTap: () => onSelectTab(ShellTab.reports),
                    ),
                  ),
                  Expanded(
                    child: _DockTab(
                      icon: Icons.more_horiz,
                      label: l10n.tabMore,
                      selected: false,
                      onTap: onMore,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockTab extends StatelessWidget {
  const _DockTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final Color foreground = selected ? colors.primary : colors.muted;
    return AppTappable(
      onTap: onTap,
      selected: selected,
      semanticsLabel: label,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.card),
      child: Container(
        constraints: const BoxConstraints(
          minHeight: SaldovoSizes.dockItemMinHeight,
        ),
        padding: const EdgeInsets.symmetric(vertical: SaldovoSpacing.xxs),
        decoration: BoxDecoration(
          color: selected ? colors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(SaldovoRadii.card),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AppIcon(icon, size: SaldovoSizes.icon, color: foreground),
            const SizedBox(height: SaldovoSpacing.xxs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: SaldovoTypography.label.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CaptureFab extends StatelessWidget {
  const _CaptureFab({
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return AppTappable(
      onTap: onTap,
      semanticsLabel: semanticsLabel,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(SaldovoRadii.card),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: SaldovoSizes.dockItemMinHeight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: SaldovoSizes.fab,
              height: SaldovoSizes.fab,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: colors.shadow,
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: AppIcon(
                Icons.add,
                size: SaldovoSizes.icon,
                color: colors.onPrimary,
              ),
            ),
            const SizedBox(height: SaldovoSpacing.xxs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: SaldovoTypography.label.copyWith(color: colors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
