import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/recurring_rule.dart';
import '../domain/recurring_status.dart';

IconData recurringTypeIcon(TransactionType type) {
  return switch (type) {
    TransactionType.expense => Icons.south_west,
    TransactionType.income => Icons.north_east,
    TransactionType.transfer => Icons.swap_horiz,
    TransactionType.adjustment => Icons.balance_outlined,
  };
}

String recurringAmountText(RecurringRule rule) {
  return switch (rule.type) {
    TransactionType.expense => AppFormats.currencyCents(-rule.amountCents),
    TransactionType.income => '+${AppFormats.currencyCents(rule.amountCents)}',
    TransactionType.transfer => AppFormats.currencyCents(rule.amountCents),
    TransactionType.adjustment => AppFormats.currencyCents(rule.amountCents),
  };
}

String recurringSemanticAmount(RecurringRule rule) {
  return switch (rule.type) {
    TransactionType.expense => AppFormats.semanticCurrencyCents(
      -rule.amountCents,
    ),
    TransactionType.income =>
      'plus ${AppFormats.semanticCurrencyCents(rule.amountCents)}',
    TransactionType.transfer => AppFormats.semanticCurrencyCents(
      rule.amountCents,
    ),
    TransactionType.adjustment => AppFormats.semanticCurrencyCents(
      rule.amountCents,
    ),
  };
}

Color recurringAmountColor(TransactionType type, SaldovoColors colors) {
  return switch (type) {
    TransactionType.expense => colors.negative,
    TransactionType.income => colors.positive,
    TransactionType.transfer => colors.ink,
    TransactionType.adjustment => colors.ink,
  };
}

String recurringAccountLabel(
  RecurringRule rule,
  AppLocalizations l10n, {
  String? accountName,
  String? targetAccountName,
}) {
  if (rule.type == TransactionType.transfer) {
    return '${accountName ?? '—'} → ${targetAccountName ?? '—'}';
  }
  return accountName ?? '—';
}

String recurringPlanSummary(RecurringRule rule, AppLocalizations l10n) {
  final String month = AppFormats.monthName(
    DateTime(2000, rule.anchorMonth, 1),
  );
  final String base = switch (rule.intervalMonths) {
    1 => l10n.recurringPlanMonthly(rule.anchorDay),
    12 => l10n.recurringPlanYearly(month, rule.anchorDay),
    final int months => l10n.recurringPlanEveryMonths(
      months,
      month,
      rule.anchorDay,
    ),
  };
  final String? endDate = rule.endDate;
  if (endDate == null) {
    return base;
  }
  final DateTime? parsed = DateTime.tryParse(endDate);
  if (parsed == null) {
    return base;
  }
  return l10n.recurringPlanUntil(base, AppFormats.shortDate(parsed));
}

String recurringNextDueLabel(RecurringRule rule, AppLocalizations l10n) {
  final DateTime? parsed = DateTime.tryParse(rule.nextDueDate);
  final String date = parsed == null
      ? rule.nextDueDate
      : AppFormats.shortDate(parsed);
  return l10n.recurringNextDue(date);
}

String recurringStatusLabel(
  RecurringRuleStatus status,
  RecurringPauseReason? pauseReason,
  AppLocalizations l10n,
) {
  if (status == RecurringRuleStatus.ended) {
    return l10n.recurringBadgeEnded;
  }
  if (status == RecurringRuleStatus.paused) {
    return switch (pauseReason) {
      RecurringPauseReason.accountArchived => l10n.recurringPauseReasonAccount,
      RecurringPauseReason.categoryArchived =>
        l10n.recurringPauseReasonCategory,
      null => l10n.recurringBadgePaused,
    };
  }
  return l10n.recurringBadgeActive;
}

/// Small text badge for derived rule status or pause reason.
class RecurringStatusBadge extends StatelessWidget {
  const RecurringStatusBadge({
    super.key,
    required this.status,
    required this.pauseReason,
  });

  final RecurringRuleStatus status;
  final RecurringPauseReason? pauseReason;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final AppLocalizations l10n = context.l10n;
    final String text = recurringStatusLabel(status, pauseReason, l10n);
    final Color background = switch (status) {
      RecurringRuleStatus.active => colors.primarySoft,
      RecurringRuleStatus.paused => colors.accentSoft,
      RecurringRuleStatus.ended => colors.surface2,
    };
    final Color foreground = switch (status) {
      RecurringRuleStatus.active => colors.primary,
      RecurringRuleStatus.paused => colors.accentText,
      RecurringRuleStatus.ended => colors.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SaldovoRadii.pill),
        border: status == RecurringRuleStatus.ended
            ? Border.all(color: colors.line)
            : null,
      ),
      child: Text(
        text,
        style: SaldovoTypography.label.copyWith(color: foreground),
      ),
    );
  }
}
