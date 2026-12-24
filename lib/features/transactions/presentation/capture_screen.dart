import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/empty_state.dart';

/// Full-screen capture modal frame. The amount-first flow arrives with Ticket 06.
class CaptureScreen extends StatelessWidget {
  const CaptureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScreenScaffold(
      title: l10n.captureTitle,
      showBackButton: true,
      backLabel: l10n.actionClose,
      backIcon: Icons.close,
      child: EmptyState.full(
        icon: Icons.edit_outlined,
        title: l10n.capturePlaceholderTitle,
        description: l10n.capturePlaceholderDescription,
      ),
    );
  }
}
