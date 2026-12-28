import 'dart:ui' show SemanticsRole;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_formats.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Progress display with a phase label and an optional determinate value (0..1).
class AppProgress extends StatelessWidget {
  const AppProgress({super.key, required this.phase, this.value, this.detail})
    : assert(value == null || (value >= 0 && value <= 1));

  final String phase;

  /// Determinate progress between 0 and 1; null for indeterminate work.
  final double? value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final double? clamped = value?.clamp(0, 1).toDouble();
    final int? percent = clamped == null ? null : (clamped * 100).round();
    final String? percentLabel = percent == null
        ? null
        : AppFormats.percent(percent / 100, fractionDigits: 0);
    final String? semanticsValue = percentLabel;

    final bool determinate = clamped != null;
    return Semantics(
      container: true,
      role: determinate
          ? SemanticsRole.progressBar
          : SemanticsRole.loadingSpinner,
      label: detail == null ? phase : '$phase, $detail',
      value: semanticsValue,
      minValue: determinate ? '0' : null,
      maxValue: determinate ? '100' : null,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    phase,
                    style: SaldovoTypography.rowTitle.copyWith(
                      color: colors.ink,
                    ),
                  ),
                ),
                if (percentLabel != null)
                  Text(
                    percentLabel,
                    style: SaldovoTypography.amountSmall.copyWith(
                      color: colors.muted,
                    ),
                  ),
              ],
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
            const SizedBox(height: SaldovoSpacing.xs),
            LinearProgressIndicator(
              value: clamped,
              minHeight: SaldovoSizes.progressHeight,
              borderRadius: BorderRadius.circular(SaldovoSizes.progressRadius),
              backgroundColor: colors.surface2,
              color: colors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
