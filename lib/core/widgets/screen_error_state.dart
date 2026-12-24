import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_icon.dart';

/// Full-area load error state with cause, retry and no financial data.
///
/// Deliberately distinct from [EmptyState]: errors are not empty states.
class ScreenErrorState extends StatelessWidget {
  const ScreenErrorState({
    super.key,
    required this.title,
    required this.onRetry,
    this.description,
  });

  final String title;
  final String? description;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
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
                  Icons.error_outline,
                  size: SaldovoSizes.iconLarge,
                  color: colors.faint,
                ),
                const SizedBox(height: SaldovoSpacing.sm),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: SaldovoTypography.title.copyWith(color: colors.ink),
                  ),
                ),
                if (description != null) ...<Widget>[
                  const SizedBox(height: SaldovoSpacing.xs),
                  Text(
                    description!,
                    textAlign: TextAlign.center,
                    style: SaldovoTypography.body.copyWith(color: colors.muted),
                  ),
                ],
                const SizedBox(height: SaldovoSpacing.lg),
                FilledButton(onPressed: onRetry, child: Text(l10n.actionRetry)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
