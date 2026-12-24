import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_formats.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../accounts/domain/account.dart';
import '../../categories/domain/category.dart';
import '../domain/transaction.dart';

String transactionTypeLabel(TransactionType type, AppLocalizations l10n) {
  return switch (type) {
    TransactionType.expense => l10n.transactionTypeExpense,
    TransactionType.income => l10n.transactionTypeIncome,
    TransactionType.transfer => l10n.transactionTypeTransfer,
    TransactionType.adjustment => l10n.adjustmentBadge,
  };
}

/// Signed cents as shown in list rows and the detail sheet.
int transactionDisplayAmountCents(Transaction transaction) {
  return switch (transaction.type) {
    TransactionType.expense => -transaction.amountCents,
    TransactionType.income => transaction.amountCents,
    TransactionType.transfer => transaction.amountCents,
    TransactionType.adjustment => transaction.amountCents,
  };
}

String transactionAmountText(Transaction transaction) {
  return switch (transaction.type) {
    TransactionType.income =>
      '+${AppFormats.currencyCents(transaction.amountCents)}',
    TransactionType.expense => AppFormats.currencyCents(
      -transaction.amountCents,
    ),
    TransactionType.transfer => AppFormats.currencyCents(
      transaction.amountCents,
    ),
    TransactionType.adjustment =>
      transaction.amountCents > 0
          ? '+${AppFormats.currencyCents(transaction.amountCents)}'
          : AppFormats.currencyCents(transaction.amountCents),
  };
}

String transactionSemanticAmount(Transaction transaction) {
  final int cents = transactionDisplayAmountCents(transaction);
  return switch (transaction.type) {
    TransactionType.income =>
      'plus ${AppFormats.semanticCurrencyCents(transaction.amountCents)}',
    TransactionType.transfer => AppFormats.semanticCurrencyCents(
      transaction.amountCents,
    ),
    TransactionType.adjustment when transaction.amountCents > 0 =>
      'plus ${AppFormats.semanticCurrencyCents(transaction.amountCents)}',
    _ => AppFormats.semanticCurrencyCents(cents),
  };
}

Color transactionAmountColor(Transaction transaction, SaldovoColors colors) {
  return switch (transaction.type) {
    TransactionType.income => colors.positive,
    TransactionType.expense => colors.negative,
    TransactionType.transfer => colors.ink,
    TransactionType.adjustment => colors.ink,
  };
}

bool transactionHasArchivedReference(
  Transaction transaction, {
  required Map<String, Account> accountsById,
  required Map<String, Category> categoriesById,
}) {
  if (accountsById[transaction.accountId]?.archivedAt != null) {
    return true;
  }
  final String? targetId = transaction.targetAccountId;
  if (targetId != null && accountsById[targetId]?.archivedAt != null) {
    return true;
  }
  final String? categoryId = transaction.categoryId;
  if (categoryId != null && categoriesById[categoryId]?.archivedAt != null) {
    return true;
  }
  return false;
}

/// Active accounts plus the currently selected archived account (if any).
List<Account> editableAccounts(
  List<Account> accounts, {
  String? currentAccountId,
}) {
  return accounts
      .where(
        (Account account) =>
            account.archivedAt == null || account.id == currentAccountId,
      )
      .toList(growable: false);
}

/// Active categories plus the currently selected archived category (if any).
List<Category> editableCategories(
  List<Category> categories, {
  String? currentCategoryId,
}) {
  return categories
      .where(
        (Category category) =>
            category.archivedAt == null || category.id == currentCategoryId,
      )
      .toList(growable: false);
}
