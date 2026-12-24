import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/recurring/domain/recurring_rule.dart';
import 'package:saldovo/features/recurring/domain/recurring_rule_validation.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

RecurringRule _valid({
  TransactionType type = TransactionType.expense,
  int amountCents = 2500,
  String accountId = 'account-1',
  String? targetAccountId,
  String? categoryId = 'category-1',
  String title = 'Miete',
  String? payee,
  int intervalMonths = 1,
  String startDate = '2026-12-24',
  int anchorMonth = 12,
  int anchorDay = 24,
  String? endDate,
}) {
  return RecurringRule(
    id: 'rule-1',
    type: type,
    amountCents: amountCents,
    accountId: accountId,
    targetAccountId: targetAccountId,
    categoryId: categoryId,
    title: title,
    payee: payee,
    intervalMonths: intervalMonths,
    startDate: startDate,
    anchorMonth: anchorMonth,
    anchorDay: anchorDay,
    endDate: endDate,
    nextDueDate: startDate,
    paused: false,
  );
}

void main() {
  final DateTime now = DateTime(2026, 12, 24, 12);

  test('accepts all valid rule types and schedule boundaries', () {
    expect(
      validateRecurringRule(rule: _valid(), now: now, creating: true),
      isEmpty,
    );
    expect(
      validateRecurringRule(
        rule: _valid(
          type: TransactionType.transfer,
          targetAccountId: 'account-2',
          categoryId: null,
          payee: null,
          intervalMonths: 12,
          anchorDay: 31,
          endDate: '2026-12-24',
        ),
        now: now,
        creating: true,
      ),
      isEmpty,
    );
    expect(
      validateRecurringRule(
        rule: _valid(
          type: TransactionType.income,
          categoryId: null,
          payee: 'Arbeitgeber',
          intervalMonths: 1,
        ),
        now: now,
        creating: true,
      ),
      isEmpty,
    );
  });

  test('rejects adjustment type and non-positive amounts', () {
    expect(
      validateRecurringRule(
        rule: _valid(type: TransactionType.adjustment, categoryId: null),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.type, RecurringError.typeInvalid),
    );
    expect(
      validateRecurringRule(
        rule: _valid(amountCents: 0),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.amount, RecurringError.amountInvalid),
    );
  });

  test('validates title, account, target, category and payee rules', () {
    expect(
      validateRecurringRule(
        rule: _valid(title: '   '),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.title, RecurringError.titleRequired),
    );
    expect(
      validateRecurringRule(
        rule: _valid(accountId: ''),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.account, RecurringError.accountRequired),
    );
    expect(
      validateRecurringRule(
        rule: _valid(
          type: TransactionType.transfer,
          categoryId: null,
          targetAccountId: 'account-1',
        ),
        now: now,
        creating: true,
      ),
      containsPair(
        RecurringField.targetAccount,
        RecurringError.targetSameAsSource,
      ),
    );
    expect(
      validateRecurringRule(
        rule: _valid(
          type: TransactionType.transfer,
          categoryId: 'category-1',
          targetAccountId: 'account-2',
        ),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.category, RecurringError.categoryNotAllowed),
    );
    expect(
      validateRecurringRule(
        rule: _valid(
          type: TransactionType.transfer,
          categoryId: null,
          targetAccountId: 'account-2',
          payee: 'Shop',
        ),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.payee, RecurringError.payeeNotAllowed),
    );
    expect(
      validateRecurringRule(
        rule: _valid(targetAccountId: 'account-2'),
        now: now,
        creating: true,
      ),
      containsPair(
        RecurringField.targetAccount,
        RecurringError.targetNotAllowed,
      ),
    );
  });

  test('validates archived references on create and edit', () {
    expect(
      validateRecurringRule(
        rule: _valid(),
        now: now,
        creating: false,
        accountArchived: true,
      ),
      containsPair(RecurringField.account, RecurringError.accountArchived),
    );
    expect(
      validateRecurringRule(
        rule: _valid(
          type: TransactionType.transfer,
          targetAccountId: 'a2',
          categoryId: null,
        ),
        now: now,
        creating: false,
        targetAccountArchived: true,
      ),
      containsPair(RecurringField.targetAccount, RecurringError.targetArchived),
    );
    expect(
      validateRecurringRule(
        rule: _valid(),
        now: now,
        creating: false,
        categoryArchived: true,
      ),
      containsPair(RecurringField.category, RecurringError.categoryArchived),
    );
  });

  test('validates schedule ranges and start/end dates', () {
    expect(
      validateRecurringRule(
        rule: _valid(intervalMonths: 13),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.interval, RecurringError.intervalInvalid),
    );
    expect(
      validateRecurringRule(
        rule: _valid(anchorMonth: 0),
        now: now,
        creating: true,
      ),
      containsPair(
        RecurringField.anchorMonth,
        RecurringError.anchorMonthInvalid,
      ),
    );
    expect(
      validateRecurringRule(
        rule: _valid(anchorDay: 32),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.anchorDay, RecurringError.anchorDayInvalid),
    );
    expect(
      validateRecurringRule(
        rule: _valid(startDate: '2026-12-23'),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.startDate, RecurringError.startDatePast),
    );
    expect(
      validateRecurringRule(
        rule: _valid(startDate: '2026-12-23'),
        now: now,
        creating: false,
      ),
      isEmpty,
    );
    expect(
      validateRecurringRule(
        rule: _valid(endDate: '2026-12-23'),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.endDate, RecurringError.endDateInvalid),
    );
    expect(
      validateRecurringRule(
        rule: _valid(startDate: '2026-13-01'),
        now: now,
        creating: true,
      ),
      containsPair(RecurringField.startDate, RecurringError.startDateInvalid),
    );
  });
}
