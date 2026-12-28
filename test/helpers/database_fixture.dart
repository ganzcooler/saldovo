import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/core/domain/name_key.dart';
import 'package:saldovo/core/ids/uuid_v7.dart';
import 'package:saldovo/features/accounts/data/mappers/account_mapper.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/budgets/data/mappers/budget_mapper.dart';
import 'package:saldovo/features/budgets/domain/budget.dart';
import 'package:saldovo/features/categories/data/mappers/category_mapper.dart';
import 'package:saldovo/features/categories/domain/category.dart';
import 'package:saldovo/features/import/data/mappers/import_mappers.dart';
import 'package:saldovo/features/import/domain/import_models.dart';
import 'package:saldovo/features/recurring/data/mappers/recurring_rule_mapper.dart';
import 'package:saldovo/features/recurring/domain/recurring_rule.dart';
import 'package:saldovo/features/transactions/data/mappers/transaction_mapper.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

class DbFixture {
  DbFixture(this.db);

  final AppDatabase db;

  Future<Account> addAccount({
    String? id,
    String name = 'Girokonto',
    AccountType type = AccountType.asset,
    AccountIcon icon = AccountIcon.bank,
    int sortOrder = 0,
    String? iban,
    DateTime? archivedAt,
  }) async {
    final Account account = Account(
      id: id ?? generateUuidV7(),
      name: name,
      type: type,
      icon: icon,
      sortOrder: sortOrder,
      iban: iban,
      archivedAt: archivedAt,
    );
    await db
        .into(db.accounts)
        .insert(account.toCompanion(nameKey: normalizeNameKey(name)));
    return account;
  }

  Future<Category> addCategory({
    String? id,
    String name = 'Lebensmittel',
    String? icon = 'shopping_cart',
    String? color = '#1E5B45',
    DateTime? archivedAt,
  }) async {
    final Category category = Category(
      id: id ?? generateUuidV7(),
      name: name,
      icon: icon,
      color: color,
      archivedAt: archivedAt,
    );
    await db
        .into(db.categories)
        .insert(category.toCompanion(nameKey: normalizeNameKey(name)));
    return category;
  }

  Future<Transaction> addTransaction({
    String? id,
    TransactionType type = TransactionType.expense,
    int amountCents = 1000,
    String occurredAt = '2026-12-10T10:00',
    required String accountId,
    String? targetAccountId,
    String? categoryId,
    String title = 'Buchung',
    String? payee,
    String? note,
    String? importBatchId,
    String? importHash,
    int? importOccurrence,
    String? recurringRuleId,
    String? occurrenceDate,
    DateTime? deletedAt,
  }) async {
    final Transaction transaction = Transaction(
      id: id ?? generateUuidV7(),
      type: type,
      amountCents: amountCents,
      occurredAt: occurredAt,
      accountId: accountId,
      targetAccountId: targetAccountId,
      categoryId: categoryId,
      title: title,
      payee: payee,
      note: note,
      importBatchId: importBatchId,
      importHash: importHash,
      importOccurrence: importOccurrence,
      recurringRuleId: recurringRuleId,
      occurrenceDate: occurrenceDate,
      deletedAt: deletedAt,
    );
    await db.into(db.transactions).insert(transaction.toInsertCompanion());
    return transaction;
  }

  Future<Budget> addBudget({
    String? id,
    required String categoryId,
    int amountCents = 50000,
    required String effectiveMonth,
    DateTime? deletedAt,
  }) async {
    final Budget budget = Budget(
      id: id ?? generateUuidV7(),
      categoryId: categoryId,
      amountCents: amountCents,
      effectiveMonth: effectiveMonth,
      deletedAt: deletedAt,
    );
    await db.into(db.budgets).insert(budget.toCompanion());
    return budget;
  }

  Future<RecurringRule> addRecurringRule({
    String? id,
    TransactionType type = TransactionType.expense,
    int amountCents = 2500,
    required String accountId,
    String? targetAccountId,
    String? categoryId,
    String title = 'Miete',
    String? payee,
    String? note,
    int intervalMonths = 1,
    String startDate = '2026-01-31',
    int anchorMonth = 1,
    int anchorDay = 31,
    String? endDate,
    String nextDueDate = '2026-01-31',
    String? lastHandledDate,
    bool paused = false,
    DateTime? deletedAt,
  }) async {
    final RecurringRule rule = RecurringRule(
      id: id ?? generateUuidV7(),
      type: type,
      amountCents: amountCents,
      accountId: accountId,
      targetAccountId: targetAccountId,
      categoryId: categoryId,
      title: title,
      payee: payee,
      note: note,
      intervalMonths: intervalMonths,
      startDate: startDate,
      anchorMonth: anchorMonth,
      anchorDay: anchorDay,
      endDate: endDate,
      nextDueDate: nextDueDate,
      lastHandledDate: lastHandledDate,
      paused: paused,
      deletedAt: deletedAt,
    );
    await db.into(db.recurringRules).insert(rule.toCompanion());
    return rule;
  }

  Future<ImportBatch> addImportBatch({
    String? id,
    required String accountId,
    String fileName = 'umsatz.csv',
    String? fileSha256,
    ImportBatchStatus status = ImportBatchStatus.committed,
    DateTime? importedAt,
    DateTime? undoneAt,
  }) async {
    final ImportBatch batch = ImportBatch(
      id: id ?? generateUuidV7(),
      accountId: accountId,
      fileName: fileName,
      fileSha256: fileSha256 ?? 'a' * 64,
      fileSize: 1024,
      importedAt: importedAt ?? DateTime.utc(2026, 12, 1, 12),
      status: status,
      mappingSnapshot: '{"formatVersion":1}',
      rowsTotal: 1,
      rowsImported: 1,
      rowsDuplicate: 0,
      rowsSkipped: 0,
      rowsWarning: 0,
      rowsError: 0,
      sumExpenseCents: 0,
      sumIncomeCents: 0,
      undoneAt: undoneAt,
    );
    await db.into(db.importBatches).insert(batch.toCompanion());
    return batch;
  }
}

Future<void> rawInsert(
  AppDatabase db,
  String sql, [
  List<Object?> variables = const <Object?>[],
]) async {
  await db.customStatement(sql, variables);
}
