import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_modal.dart';
import '../data/recurring_repository_provider.dart';
import '../domain/recurring_archive_impact.dart';

/// Reads the affected active rules for an account archive. Errors propagate so
/// callers can show an inline error/retry instead of fabricating a count.
Future<int> affectedRecurringRulesForAccountArchive(
  WidgetRef ref,
  String accountId,
) async {
  final rules = await ref.read(recurringRepositoryProvider).getAll();
  return countActiveRecurringRulesAffectedByAccountArchive(rules, accountId);
}

/// Reads the affected active rules for a category archive.
Future<int> affectedRecurringRulesForCategoryArchive(
  WidgetRef ref,
  String categoryId,
) async {
  final rules = await ref.read(recurringRepositoryProvider).getAll();
  return countActiveRecurringRulesAffectedByCategoryArchive(rules, categoryId);
}

/// Counts affected recurring rules and shows the archive confirmation when a
/// warning body exists or at least one rule will be paused. Returns whether
/// the archive may proceed.
Future<bool> confirmArchiveIfNeeded({
  required BuildContext context,
  required Future<int> Function() countAffected,
  required String title,
  String? body,
  Key? confirmKey,
  Key? cancelKey,
}) async {
  final int affectedRules = await countAffected();
  if (!context.mounted) {
    return false;
  }
  if (body == null && affectedRules == 0) {
    return true;
  }
  return confirmArchiveWithRecurringPause(
    context: context,
    title: title,
    body: body,
    affectedRules: affectedRules,
    confirmKey: confirmKey,
    cancelKey: cancelKey,
  );
}

/// Shared archive confirmation dialog naming how many active recurring rules
/// will be paused automatically.
Future<bool> confirmArchiveWithRecurringPause({
  required BuildContext context,
  required String title,
  required int affectedRules,
  String? body,
  Key? confirmKey,
  Key? cancelKey,
}) async {
  final AppLocalizations l10n = context.l10n;
  final TextStyle textStyle = SaldovoTypography.body.copyWith(
    color: context.saldovoColors.ink,
  );
  final bool? confirmed = await showAppDialog<bool>(
    context: context,
    title: title,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (body != null) ...<Widget>[
          Text(body, style: textStyle),
          const SizedBox(height: SaldovoSpacing.xs),
        ],
        Text(l10n.recurringArchivePauseCount(affectedRules), style: textStyle),
      ],
    ),
    actions: <Widget>[
      Builder(
        builder: (BuildContext dialogContext) => TextButton(
          key: cancelKey,
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.actionCancel),
        ),
      ),
      Builder(
        builder: (BuildContext dialogContext) => FilledButton(
          key: confirmKey,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.actionArchive),
        ),
      ),
    ],
  );
  return confirmed == true;
}
