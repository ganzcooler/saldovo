import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_icon.dart';

/// Persistent inline error banner with a retry action.
///
/// Stays visible until the operation succeeds or the caller removes it; never
/// used as a transient toast. Announced once as a live region.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    required this.onRetry,
    this.retryLabel,
  });

  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.negativeSoft,
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
          border: Border.all(color: colors.negative),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SaldovoSpacing.sm,
            SaldovoSpacing.xs,
            SaldovoSpacing.xs,
            SaldovoSpacing.xs,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: AppIcon(
                  Icons.error_outline,
                  size: 20,
                  color: colors.negative,
                ),
              ),
              const SizedBox(width: SaldovoSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        message,
                        style: SaldovoTypography.body.copyWith(
                          color: colors.ink,
                        ),
                      ),
                    ),
                    if (onRetry != null)
                      Padding(
                        padding: const EdgeInsets.only(top: SaldovoSpacing.xxs),
                        child: TextButton(
                          onPressed: onRetry,
                          child: Text(retryLabel ?? context.l10n.actionRetry),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
