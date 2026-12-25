import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../backup/data/backup_providers.dart';
import '../../backup/domain/backup_app_info.dart';
import 'app_info_provider.dart';
import 'more_entry.dart';

/// Settings hub reached from the Mehr slot.
///
/// The five groups are fixed by the design system. Feature tickets replace the
/// placeholder destinations with their real screens.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  String _lastBackupValue(
    AppLocalizations l10n,
    AsyncValue<DateTime?> lastBackup,
  ) {
    return lastBackup.when(
      data: (DateTime? value) => value == null
          ? l10n.moreLastBackupNone
          : l10n.moreLastBackupValue(AppFormats.dateTime(value.toLocal())),
      loading: () => l10n.moreLastBackupUnavailable,
      error: (Object error, StackTrace stackTrace) =>
          l10n.moreLastBackupUnavailable,
    );
  }

  String _versionValue(
    AppLocalizations l10n,
    AsyncValue<BackupAppInfo?> appInfo,
  ) {
    return appInfo.when(
      data: (BackupAppInfo? info) => info == null || info.version.trim().isEmpty
          ? l10n.moreVersionValue
          : l10n.moreVersionBuildValue(info.version, info.buildNumber),
      loading: () => l10n.moreVersionValue,
      error: (Object error, StackTrace stackTrace) => l10n.moreVersionValue,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<DateTime?> lastBackup = ref.watch(lastBackupAtProvider);
    final AsyncValue<BackupAppInfo?> appInfo = ref.watch(appInfoProvider);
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
                const _MoreNavRow(entry: MoreEntry.accounts),
                const _MoreNavRow(entry: MoreEntry.categories),
                const _MoreNavRow(entry: MoreEntry.budgets),
                const _MoreNavRow(entry: MoreEntry.recurring),
              ],
            ),
            _SettingsGroup(
              title: l10n.moreGroupSecurity,
              rows: <Widget>[
                const _MoreNavRow(entry: MoreEntry.appLock),
                const _MoreNavRow(entry: MoreEntry.createBackup),
                const _MoreNavRow(entry: MoreEntry.restoreBackup),
                _MoreInfoRow(
                  icon: Icons.schedule_outlined,
                  title: l10n.moreLastBackup,
                  value: _lastBackupValue(l10n, lastBackup),
                ),
                _MoreInfoRow(
                  icon: Icons.shield_outlined,
                  title: l10n.moreAutoBackup,
                  value: l10n.moreAutoBackupDetail,
                  detail: l10n.moreAutoBackupExplanation,
                ),
              ],
            ),
            _SettingsGroup(
              title: l10n.moreGroupData,
              rows: <Widget>[
                const _MoreNavRow(entry: MoreEntry.csvImport),
                const _MoreNavRow(entry: MoreEntry.deleteAllData),
              ],
            ),
            _SettingsGroup(
              title: l10n.moreGroupAppearance,
              rows: <Widget>[
                const _MoreNavRow(entry: MoreEntry.appearance),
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
                const _MoreBrandRow(),
                _MoreInfoRow(
                  icon: Icons.info_outline,
                  title: l10n.moreVersion,
                  value: _versionValue(l10n, appInfo),
                ),
                _MoreInfoRow(
                  icon: Icons.gavel_outlined,
                  title: l10n.moreLicense,
                  value: l10n.moreLicenseValue,
                ),
                const _MoreNavRow(entry: MoreEntry.openSource),
                const _MoreNavRow(entry: MoreEntry.privacy),
                const _MoreNavRow(entry: MoreEntry.diagnostics),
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
                        indent:
                            SaldovoSpacing.md +
                            SaldovoSizes.settingsIconContainer +
                            SaldovoSpacing.sm,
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
            width: SaldovoSizes.settingsIconContainer,
            height: SaldovoSizes.settingsIconContainer,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: AppIcon(
              icon,
              size: SaldovoSizes.iconSmall,
              color: iconColor,
            ),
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
                  const SizedBox(height: SaldovoSpacing.xxs),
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

class _MoreBrandRow extends StatelessWidget {
  const _MoreBrandRow();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      container: true,
      label: l10n.appTitle,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: SaldovoSizes.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SaldovoSpacing.md,
            vertical: SaldovoSpacing.sm,
          ),
          child: Row(
            children: <Widget>[
              Image.asset(
                'assets/branding/saldovo_app_icon.png',
                width: 36,
                height: 36,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: SaldovoSpacing.sm),
              Expanded(
                child: Text(
                  l10n.appTitle,
                  style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreNavRow extends StatelessWidget {
  const _MoreNavRow({required this.entry});

  final MoreEntry entry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String title = entry.title(l10n);
    final String? detail = entry.detail(l10n);
    final String label = detail == null ? title : '$title, $detail';
    return AppTappable(
      semanticsLabel: label,
      excludeSemantics: true,
      borderRadius: BorderRadius.zero,
      onTap: () => MoreEntryRoute(entryId: entry.name).push<void>(context),
      child: _RowContent(
        icon: entry.icon,
        title: title,
        detail: detail,
        danger: entry.danger,
        trailing: AppIcon(
          Icons.chevron_right,
          size: SaldovoSizes.iconSmall,
          color: colors.faint,
        ),
      ),
    );
  }
}

class _MoreInfoRow extends StatelessWidget {
  const _MoreInfoRow({
    required this.icon,
    required this.title,
    required this.value,
    this.detail,
  });

  final IconData icon;
  final String title;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final String semanticsLabel = detail == null
        ? '$title, $value'
        : '$title, $value, $detail';
    return Semantics(
      container: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: _RowContent(
        icon: icon,
        title: title,
        detail: detail,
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
