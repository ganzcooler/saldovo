import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/empty_state.dart';
import 'more_entry.dart';

/// Safe destination for More entries whose feature ticket has not landed yet.
class MorePlaceholderScreen extends StatelessWidget {
  const MorePlaceholderScreen({super.key, required this.entry});

  final MoreEntry entry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScreenScaffold(
      title: entry.title(l10n),
      showBackButton: true,
      child: EmptyState.full(
        icon: Icons.construction_outlined,
        title: l10n.placeholderTitle,
        description: l10n.placeholderDescription,
      ),
    );
  }
}
