import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/error_banner.dart';
import '../domain/user_preferences.dart';
import 'appearance_controller.dart';

/// Mehr → Darstellung: theme mode and app text-size presets.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AppearanceState state = ref.watch(appearanceControllerProvider);
    final AppearanceController controller = ref.read(
      appearanceControllerProvider.notifier,
    );
    return AppScreenScaffold(
      title: l10n.appearanceTitle,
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
            if (state.writeError != null) ...<Widget>[
              ErrorBanner(
                message: appErrorMessage(state.writeError!, l10n),
                onRetry: () => unawaited(controller.retry()),
              ),
              const SizedBox(height: SaldovoSpacing.md),
            ],
            _AppearanceSection(
              title: l10n.appearanceThemeSection,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<AppThemeMode>(
                  segments: <ButtonSegment<AppThemeMode>>[
                    ButtonSegment<AppThemeMode>(
                      value: AppThemeMode.system,
                      label: Text(l10n.appearanceThemeSystem),
                    ),
                    ButtonSegment<AppThemeMode>(
                      value: AppThemeMode.light,
                      label: Text(l10n.appearanceThemeLight),
                    ),
                    ButtonSegment<AppThemeMode>(
                      value: AppThemeMode.dark,
                      label: Text(l10n.appearanceThemeDark),
                    ),
                  ],
                  selected: <AppThemeMode>{state.themeMode},
                  onSelectionChanged: (Set<AppThemeMode> selection) {
                    if (selection.isNotEmpty) {
                      unawaited(controller.setThemeMode(selection.first));
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            _AppearanceSection(
              title: l10n.appearanceTextSizeSection,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<double>(
                  segments: <ButtonSegment<double>>[
                    ButtonSegment<double>(
                      value: minTextScale,
                      label: Text(l10n.appearanceTextSizeStandard),
                    ),
                    ButtonSegment<double>(
                      value: mediumTextScale,
                      label: Text(l10n.appearanceTextSizeLarge),
                    ),
                    ButtonSegment<double>(
                      value: largeTextScale,
                      label: Text(l10n.appearanceTextSizeXLarge),
                    ),
                  ],
                  selected: <double>{state.textScale},
                  onSelectionChanged: (Set<double> selection) {
                    if (selection.isNotEmpty) {
                      unawaited(controller.setTextScale(selection.first));
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.saldovoColors.surface,
                borderRadius: BorderRadius.circular(SaldovoRadii.card),
                border: Border.all(color: context.saldovoColors.line),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SaldovoSpacing.md,
                  vertical: SaldovoSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    AppIcon(
                      Icons.palette_outlined,
                      size: SaldovoSizes.iconSmall,
                      color: context.saldovoColors.muted,
                    ),
                    const SizedBox(width: SaldovoSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.appearanceColorSchemeLine,
                        style: SaldovoTypography.body.copyWith(
                          color: context.saldovoColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Column(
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
        Align(alignment: Alignment.centerLeft, child: child),
      ],
    );
  }
}
