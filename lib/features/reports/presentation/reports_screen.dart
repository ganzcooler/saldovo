import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/router/shell_tab.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';

/// Static reports entry: opens the monthly report, without its own loading or
/// error state.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return AppScreenScaffold(
      title: l10n.tabReports,
      shellTab: ShellTab.reports,
      child: SingleChildScrollView(
        key: const ValueKey<String>('reports-entry'),
        padding: const EdgeInsets.all(SaldovoSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.reportsEntryDescription,
              style: SaldovoTypography.body.copyWith(color: colors.muted),
            ),
            const SizedBox(height: SaldovoSpacing.md),
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(SaldovoRadii.card),
                border: Border.all(color: colors.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: AppTappable(
                key: const ValueKey<String>('reports-monthly-report-action'),
                semanticsLabel: l10n.reportsMonthlyReportAction,
                excludeSemantics: true,
                borderRadius: BorderRadius.zero,
                onTap: () {
                  unawaited(const MonthlyReportRoute().push<void>(context));
                },
                child: Padding(
                  padding: const EdgeInsets.all(SaldovoSpacing.md),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.primarySoft,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: AppIcon(
                          Icons.bar_chart_outlined,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: SaldovoSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              l10n.reportsMonthlyReportAction,
                              style: SaldovoTypography.rowTitle.copyWith(
                                color: colors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.reportsEntryCardSubtitle,
                              style: SaldovoTypography.rowDetail.copyWith(
                                color: colors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: SaldovoSpacing.xs),
                      AppIcon(Icons.chevron_right, color: colors.muted),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
