import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import 'more_entry.dart';

/// Settings hub reached from the Mehr slot.
///
/// The five groups are fixed by the design system. Feature tickets replace the
/// placeholder destinations with their real screens.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScreenScaffold(
      title: l10n.moreTitle,
      showBackButton: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.md,
          SaldovoSpacing.xs,
          SaldovoSpacing.md,
          SaldovoSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _SettingsGroup(
              title: l10n.moreGroupManage,
              rows: <Widget>[
                _MoreNavRow(
                  icon: Icons.account_balance_outlined,
                  title: l10n.moreAccounts,
                  entry: MoreEntry.accounts,
                ),
                _MoreNavRow(
                  icon: Icons.sell_outlined,
                  title: l10n.moreCategories,
                  entry: MoreEntry.categories,
                ),
                _MoreNavRow(
                  icon: Icons.savings_outlined,
                  title: l10n.moreBudgets,
                  entry: MoreEntry.budgets,
                ),
                _MoreNavRow(
                  icon: Icons.repeat,
                  title: l10n.moreRecurring,
                  entry: MoreEntry.recurring,
                ),
              ],
            ),
            _SettingsGroup(
              title: l10n.moreGroupSecurity,
              rows: <Widget>[
                _MoreNavRow(
                  icon: Icons.lock_outline,
                  title: l10n.moreAppLock,
                  detail: l10n.moreAppLockDetail,
                  entry: MoreEntry.appLock,
                ),
                _MoreNavRow(
                  icon: Icons.download_outlined,
                  title: l10n.moreCreateBackup,
                  entry: MoreEntry.createBackup,
                ),
                _MoreNavRow(
                  icon: Icons.upload_outlined,
                  title: l10n.moreRestoreBackup,
                  entry: MoreEntry.restoreBackup,
                ),
                _MoreInfoRow(
                  icon: Icons.schedule_outlined,
                  title: l10n.moreLastBackup,
                  value: l10n.moreLastBackupNone,
                ),
                _MoreInfoRow(
                  icon: Icons.shield_outlined,
                  title: l10n.moreAutoBackup,
                  value: l10n.moreAutoBackupDetail,
                ),
              ],
            ),
            _SettingsGroup(
              title: l10n.moreGroupData,
              rows: <Widget>[
                _MoreNavRow(
                  icon: Icons.list_alt_outlined,
                  title: l10n.moreCsvImport,
                  entry: MoreEntry.csvImport,
                ),
                _MoreNavRow(
                  icon: Icons.delete_outline,
                  title: l10n.moreDeleteAllData,
                  entry: MoreEntry.deleteAllData,
                  danger: true,
                ),
              ],
            ),
            _SettingsGroup(
              title: l10n.moreGroupAppearance,
              rows: <Widget>[
                _MoreNavRow(
                  icon: Icons.palette_outlined,
                  title: l10n.moreAppearance,
                  detail: l10n.moreAppearanceDetail,
                  entry: MoreEntry.appearance,
                ),
                _MoreInfoRow(
                  icon: Icons.color_lens_outlined,
                  title: l10n.moreColorScheme,
                  value: l10n.moreColorSchemeValue,
                ),
              ],
            ),
            _SettingsGroup(
              title: l10n.moreGroupAbout,
              rows: <Widget>[
                _MoreInfoRow(
                  icon: Icons.info_outline,
                  title: l10n.moreVersion,
                  value: l10n.moreVersionValue,
                ),
                _MoreInfoRow(
                  icon: Icons.gavel_outlined,
                  title: l10n.moreLicense,
                  value: l10n.moreLicenseValue,
                ),
                _MoreNavRow(
                  icon: Icons.article_outlined,
                  title: l10n.moreOpenSource,
                  entry: MoreEntry.openSource,
                ),
                _MoreNavRow(
                  icon: Icons.privacy_tip_outlined,
                  title: l10n.morePrivacy,
                  entry: MoreEntry.privacy,
                ),
                _MoreNavRow(
                  icon: Icons.bug_report_outlined,
                  title: l10n.moreDiagnostics,
                  entry: MoreEntry.diagnostics,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: SaldovoSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.xs,
              0,
              SaldovoSpacing.xs,
              SaldovoSpacing.xs,
            ),
            child: Semantics(
              header: true,
              child: Text(
                title.toUpperCase(),
                style: SaldovoTypography.section.copyWith(color: colors.muted),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(SaldovoRadii.card),
              border: Border.all(color: colors.line),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(SaldovoRadii.card),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < rows.length; i++) ...<Widget>[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 60,
                        color: colors.line,
                      ),
                    rows[i],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RowContent extends StatelessWidget {
  const _RowContent({
    required this.icon,
    required this.title,
    this.detail,
    this.trailing,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final Widget? trailing;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final Color iconColor = danger ? colors.negative : colors.primary;
    final Color iconBg = danger ? colors.negativeSoft : colors.primarySoft;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.sm,
        vertical: SaldovoSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: AppIcon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: SaldovoSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  style: SaldovoTypography.rowTitle.copyWith(
                    color: danger ? colors.negative : colors.ink,
                  ),
                ),
                if (detail != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    style: SaldovoTypography.rowDetail.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: SaldovoSpacing.xs),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _MoreNavRow extends StatelessWidget {
  const _MoreNavRow({
    required this.icon,
    required this.title,
    required this.entry,
    this.detail,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final MoreEntry entry;
  final String? detail;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final String label = detail == null ? title : '$title, $detail';
    return AppTappable(
      semanticsLabel: label,
      excludeSemantics: true,
      borderRadius: BorderRadius.zero,
      onTap: () => MoreEntryRoute(entryId: entry).push<void>(context),
      child: _RowContent(
        icon: icon,
        title: title,
        detail: detail,
        danger: danger,
        trailing: AppIcon(Icons.chevron_right, size: 20, color: colors.faint),
      ),
    );
  }
}

class _MoreInfoRow extends StatelessWidget {
  const _MoreInfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      container: true,
      label: '$title, $value',
      excludeSemantics: true,
      child: _RowContent(
        icon: icon,
        title: title,
        trailing: Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
          ),
        ),
      ),
    );
  }
}
