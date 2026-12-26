import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_progress.dart';

/// Blocking, non-cancellable Data Reset progress.
class DataResetProgressScreen extends StatelessWidget {
  const DataResetProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return PopScope(
      canPop: false,
      child: Scaffold(
        key: const ValueKey<String>('data-reset-progress-screen'),
        backgroundColor: colors.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SaldovoSizes.contentMaxWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.all(SaldovoSpacing.xl),
                child: AppProgress(
                  key: const ValueKey<String>('data-reset-progress'),
                  phase: l10n.dataResetProgressPhase,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
