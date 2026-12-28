import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_icon.dart';

/// Inline validation error with icon and live-region announcement.
class AppInlineError extends StatelessWidget {
  const AppInlineError({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: AppIcon(
              Icons.error_outline,
              size: 16,
              color: colors.negative,
            ),
          ),
          const SizedBox(width: SaldovoSpacing.xxs),
          Expanded(
            child: Text(
              message,
              style: SaldovoTypography.rowDetail.copyWith(
                color: colors.negative,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
