import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_icon.dart';

/// Generic full-screen fallback for unexpected errors. Contains no financial
/// data and offers a retry/home action where available.
class AppUnexpectedErrorView extends StatelessWidget {
  const AppUnexpectedErrorView({
    super.key,
    this.message,
    this.onRetry,
    this.onGoHome,
  });

  /// Overrides the localised generic message (used when no Localizations exist).
  final String? message;
  final VoidCallback? onRetry;
  final VoidCallback? onGoHome;

  static const String fallbackMessage =
      'Etwas ist schiefgelaufen. Bitte versuche es erneut.';

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final AppLocalizations? l10n = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    final String resolvedMessage =
        message ?? l10n?.errorUnexpected ?? fallbackMessage;
    final String retryLabel = l10n?.actionRetry ?? 'Erneut versuchen';
    final String homeLabel = l10n?.actionToHome ?? 'Zur Startseite';

    return Material(
      color: colors.bg,
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SaldovoSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SaldovoSizes.contentMaxWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AppIcon(
                    Icons.warning_amber_rounded,
                    size: 32,
                    color: colors.faint,
                  ),
                  const SizedBox(height: SaldovoSpacing.sm),
                  Text(
                    resolvedMessage,
                    textAlign: TextAlign.center,
                    style: SaldovoTypography.title.copyWith(color: colors.ink),
                  ),
                  if (onRetry != null || onGoHome != null) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: SaldovoSpacing.xs,
                      runSpacing: SaldovoSpacing.xs,
                      children: <Widget>[
                        if (onRetry != null)
                          FilledButton(
                            onPressed: onRetry,
                            child: Text(retryLabel),
                          ),
                        if (onGoHome != null)
                          TextButton(
                            onPressed: onGoHome,
                            child: Text(homeLabel),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
