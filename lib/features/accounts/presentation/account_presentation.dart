import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../domain/account.dart';

extension AccountTypePresentation on AccountType {
  String label(AppLocalizations l10n) {
    return switch (this) {
      AccountType.asset => l10n.accountTypeAsset,
      AccountType.liability => l10n.accountTypeLiability,
    };
  }

  AccountIcon get defaultIcon {
    return switch (this) {
      AccountType.asset => AccountIcon.bank,
      AccountType.liability => AccountIcon.card,
    };
  }
}

extension AccountIconPresentation on AccountIcon {
  IconData get iconData {
    return switch (this) {
      AccountIcon.bank => Icons.account_balance_outlined,
      AccountIcon.savings => Icons.savings_outlined,
      AccountIcon.cash => Icons.payments_outlined,
      AccountIcon.card => Icons.credit_card_outlined,
      AccountIcon.loan => Icons.request_quote_outlined,
      AccountIcon.wallet => Icons.account_balance_wallet_outlined,
      AccountIcon.piggy => Icons.savings,
      AccountIcon.safe => Icons.lock_outline,
      AccountIcon.home => Icons.home_outlined,
      AccountIcon.other => Icons.category_outlined,
    };
  }

  String label(AppLocalizations l10n) {
    return switch (this) {
      AccountIcon.bank => l10n.accountIconBank,
      AccountIcon.savings => l10n.accountIconSavings,
      AccountIcon.cash => l10n.accountIconCash,
      AccountIcon.card => l10n.accountIconCard,
      AccountIcon.loan => l10n.accountIconLoan,
      AccountIcon.wallet => l10n.accountIconWallet,
      AccountIcon.piggy => l10n.accountIconPiggy,
      AccountIcon.safe => l10n.accountIconSafe,
      AccountIcon.home => l10n.accountIconHome,
      AccountIcon.other => l10n.accountIconOther,
    };
  }
}

/// Small pill marking archived accounts/categories.
class ArchivedBadge extends StatelessWidget {
  const ArchivedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(SaldovoRadii.pill),
        border: Border.all(color: colors.line),
      ),
      child: Text(
        context.l10n.accountsArchivedBadge,
        style: SaldovoTypography.label.copyWith(color: colors.muted),
      ),
    );
  }
}
