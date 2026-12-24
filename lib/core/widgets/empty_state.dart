import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_icon.dart';

/// Shared empty-state component with three variants:
/// full-page, compact inline, and plain hint (no CTA).
class EmptyState extends StatelessWidget {
  const EmptyState.full({
    super.key,
    required this.title,
    required this.description,
    this.icon,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  }) : variant = EmptyStateVariant.full;

  const EmptyState.compact({
    super.key,
    required this.title,
    required this.description,
    this.icon,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  }) : variant = EmptyStateVariant.compact;

  const EmptyState.hint({
    super.key,
    required this.title,
    required this.description,
    this.icon,
  }) : variant = EmptyStateVariant.hint,
       primaryActionLabel = null,
       onPrimaryAction = null,
       secondaryActionLabel = null,
       onSecondaryAction = null;

  final EmptyStateVariant variant;
  final String title;
  final String description;
  final IconData? icon;
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    assert(
      (primaryActionLabel == null) == (onPrimaryAction == null),
      'primaryActionLabel and onPrimaryAction must be provided together',
    );
    assert(
      (secondaryActionLabel == null) == (onSecondaryAction == null),
      'secondaryActionLabel and onSecondaryAction must be provided together',
    );

    return switch (variant) {
      EmptyStateVariant.full => _buildFull(context),
      EmptyStateVariant.compact => _buildCompact(context),
      EmptyStateVariant.hint => _buildHint(context),
    };
  }

  Widget _buildFull(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SaldovoSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                AppIcon(icon!, size: 32, color: colors.faint),
                const SizedBox(height: SaldovoSpacing.sm),
              ],
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: SaldovoTypography.title.copyWith(color: colors.ink),
                ),
              ),
              const SizedBox(height: SaldovoSpacing.xs),
              Text(
                description,
                textAlign: TextAlign.center,
                style: SaldovoTypography.body.copyWith(color: colors.muted),
              ),
              if (primaryActionLabel != null) ...<Widget>[
                const SizedBox(height: SaldovoSpacing.lg),
                FilledButton(
                  onPressed: onPrimaryAction,
                  child: Text(primaryActionLabel!),
                ),
              ],
              if (secondaryActionLabel != null) ...<Widget>[
                const SizedBox(height: SaldovoSpacing.xs),
                TextButton(
                  onPressed: onSecondaryAction,
                  child: Text(secondaryActionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Padding(
      padding: const EdgeInsets.all(SaldovoSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: AppIcon(icon!, size: 18, color: colors.faint),
                ),
                const SizedBox(width: SaldovoSpacing.xs),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      style: SaldovoTypography.rowTitle.copyWith(
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: SaldovoSpacing.xxs),
                    Text(
                      description,
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (primaryActionLabel != null || secondaryActionLabel != null)
            Padding(
              padding: const EdgeInsets.only(top: SaldovoSpacing.xs),
              child: Wrap(
                spacing: SaldovoSpacing.xs,
                runSpacing: SaldovoSpacing.xxs,
                children: <Widget>[
                  if (primaryActionLabel != null)
                    FilledButton(
                      onPressed: onPrimaryAction,
                      child: Text(primaryActionLabel!),
                    ),
                  if (secondaryActionLabel != null)
                    TextButton(
                      onPressed: onSecondaryAction,
                      child: Text(secondaryActionLabel!),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHint(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Padding(
      padding: const EdgeInsets.all(SaldovoSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: AppIcon(icon!, size: 18, color: colors.faint),
            ),
            const SizedBox(width: SaldovoSpacing.xs),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
                ),
                const SizedBox(height: SaldovoSpacing.xxs),
                Text(
                  description,
                  style: SaldovoTypography.rowDetail.copyWith(
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum EmptyStateVariant { full, compact, hint }
