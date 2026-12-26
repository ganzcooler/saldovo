import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/app_tappable.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../data/license_providers.dart';
import '../domain/app_license.dart';

/// Mehr → Über → Open Source: bundled offline Flutter/package license list.
class OpenSourceLicensesScreen extends ConsumerStatefulWidget {
  const OpenSourceLicensesScreen({super.key});

  @override
  ConsumerState<OpenSourceLicensesScreen> createState() =>
      _OpenSourceLicensesScreenState();
}

class _OpenSourceLicensesScreenState
    extends ConsumerState<OpenSourceLicensesScreen> {
  final Set<int> _expanded = <int>{};

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<AppLicenseEntry>> licenses = ref.watch(
      appLicensesProvider,
    );
    return AppScreenScaffold(
      title: l10n.moreOpenSource,
      showBackButton: true,
      child: licenses.when(
        loading: () => const _LicenseLoading(),
        error: (Object error, StackTrace stackTrace) => ScreenErrorState(
          title: l10n.openSourceLoadError,
          description: appErrorMessage(error, l10n),
          onRetry: () => ref.invalidate(appLicensesProvider),
        ),
        data: (List<AppLicenseEntry> entries) {
          if (entries.isEmpty) {
            return EmptyState.full(
              icon: Icons.article_outlined,
              title: l10n.openSourceEmptyTitle,
              description: l10n.openSourceEmptyDescription,
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.xs,
              SaldovoSpacing.md,
              SaldovoSpacing.xxl,
            ),
            itemCount: entries.length + 1,
            itemBuilder: (BuildContext context, int index) {
              if (index == 0) {
                return _LicenseHeaderRow(l10n: l10n);
              }
              final int entryIndex = index - 1;
              final AppLicenseEntry entry = entries[entryIndex];
              final bool expanded = _expanded.contains(entryIndex);
              return _LicenseRow(
                key: ValueKey<String>('license-row-$entryIndex'),
                entry: entry,
                expanded: expanded,
                onToggle: () {
                  setState(() {
                    if (expanded) {
                      _expanded.remove(entryIndex);
                    } else {
                      _expanded.add(entryIndex);
                    }
                  });
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _LicenseLoading extends StatelessWidget {
  const _LicenseLoading();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Semantics(
      container: true,
      liveRegion: true,
      label: l10n.openSourceLoading,
      child: const ExcludeSemantics(
        child: DelayedSkeleton(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              SaldovoSpacing.md,
              SaldovoSpacing.xs,
              SaldovoSpacing.md,
              SaldovoSpacing.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      flex: 2,
                      child: SkeletonBox(width: 72, height: 10),
                    ),
                    SizedBox(width: SaldovoSpacing.sm),
                    Expanded(
                      flex: 3,
                      child: SkeletonBox(width: 88, height: 10),
                    ),
                  ],
                ),
                SizedBox(height: SaldovoSpacing.sm),
                SkeletonRow(showTrailing: false),
                SkeletonRow(showTrailing: false),
                SkeletonRow(showTrailing: false),
                SkeletonRow(showTrailing: false),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LicenseHeaderRow extends StatelessWidget {
  const _LicenseHeaderRow({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      header: true,
      container: true,
      label:
          '${l10n.openSourceColumnPackage}, '
          '${l10n.openSourceColumnLicense}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.sm,
          SaldovoSpacing.xs,
          SaldovoSpacing.sm,
          SaldovoSpacing.xs,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              flex: 2,
              child: Text(
                l10n.openSourceColumnPackage,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: SaldovoSpacing.sm),
            Expanded(
              flex: 3,
              child: Text(
                l10n.openSourceColumnLicense,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: SaldovoSpacing.xs + SaldovoSizes.iconSmall),
          ],
        ),
      ),
    );
  }
}

class _LicenseRow extends StatelessWidget {
  const _LicenseRow({
    super.key,
    required this.entry,
    required this.expanded,
    required this.onToggle,
  });

  final AppLicenseEntry entry;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final String semanticLabel = l10n.openSourceRowSemantics(
      entry.packageLabel,
      entry.summary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.line),
            borderRadius: BorderRadius.circular(SaldovoRadii.field),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppTappable(
                semanticsLabel: semanticLabel,
                excludeSemantics: true,
                borderRadius: BorderRadius.circular(SaldovoRadii.field),
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SaldovoSpacing.sm,
                    vertical: SaldovoSpacing.sm,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 2,
                        child: Text(
                          entry.packageLabel,
                          style: SaldovoTypography.rowTitle.copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: SaldovoSpacing.sm),
                      Expanded(
                        flex: 3,
                        child: Text(
                          entry.summary,
                          style: SaldovoTypography.rowDetail.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: SaldovoSpacing.xs),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: AppIcon(
                          expanded ? Icons.expand_less : Icons.expand_more,
                          size: SaldovoSizes.iconSmall,
                          color: colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (expanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SaldovoSpacing.sm,
                    SaldovoSpacing.sm,
                    SaldovoSpacing.sm,
                    SaldovoSpacing.md,
                  ),
                  child: Semantics(
                    container: true,
                    child: Text(
                      entry.text,
                      style: SaldovoTypography.body.copyWith(color: colors.ink),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: SaldovoSpacing.xs),
      ],
    );
  }
}
