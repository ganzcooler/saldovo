import '../../../core/time/wall_clock.dart';
import '../../transactions/domain/transaction.dart';
import 'recurring_rule.dart';

/// Fields validated on the recurring rule form, in visual focus order.
enum RecurringField {
  type,
  amount,
  title,
  account,
  targetAccount,
  category,
  payee,
  interval,
  startDate,
  anchorMonth,
  anchorDay,
  endDate,
}

/// Inline validation errors for recurring rules.
enum RecurringError {
  typeInvalid,
  amountInvalid,
  titleRequired,
  accountRequired,
  accountArchived,
  targetRequired,
  targetArchived,
  targetSameAsSource,
  targetNotAllowed,
  categoryInvalid,
  categoryArchived,
  categoryNotAllowed,
  payeeNotAllowed,
  intervalInvalid,
  startDateInvalid,
  startDatePast,
  anchorMonthInvalid,
  anchorDayInvalid,
  endDateInvalid,
}

/// Validates a recurring rule's content and schedule.
///
/// [creating] enforces a non-past `start_date`; existing rules keep their
/// immutable anchor date even when it lies in the past. Archived references
/// are always rejected; the form keeps the current archived value visible but
/// blocks saving until an active replacement is selected.
Map<RecurringField, RecurringError> validateRecurringRule({
  required RecurringRule rule,
  required DateTime now,
  required bool creating,
  bool accountExists = true,
  bool targetAccountExists = true,
  bool categoryExists = true,
  bool accountArchived = false,
  bool targetAccountArchived = false,
  bool categoryArchived = false,
}) {
  final Map<RecurringField, RecurringError> errors =
      <RecurringField, RecurringError>{};

  if (rule.type == TransactionType.adjustment) {
    errors[RecurringField.type] = RecurringError.typeInvalid;
  }
  if (rule.amountCents <= 0) {
    errors[RecurringField.amount] = RecurringError.amountInvalid;
  }
  if (rule.title.trim().isEmpty) {
    errors[RecurringField.title] = RecurringError.titleRequired;
  }
  if (rule.accountId.isEmpty || !accountExists) {
    errors[RecurringField.account] = RecurringError.accountRequired;
  } else if (accountArchived) {
    errors[RecurringField.account] = RecurringError.accountArchived;
  }

  final bool isTransfer = rule.type == TransactionType.transfer;
  if (isTransfer) {
    final String? targetId = rule.targetAccountId;
    if (targetId == null || targetId.isEmpty || !targetAccountExists) {
      errors[RecurringField.targetAccount] = RecurringError.targetRequired;
    } else if (targetId == rule.accountId) {
      errors[RecurringField.targetAccount] = RecurringError.targetSameAsSource;
    } else if (targetAccountArchived) {
      errors[RecurringField.targetAccount] = RecurringError.targetArchived;
    }
    if (rule.categoryId != null) {
      errors[RecurringField.category] = RecurringError.categoryNotAllowed;
    }
    if (rule.payee != null) {
      errors[RecurringField.payee] = RecurringError.payeeNotAllowed;
    }
  } else {
    if (rule.targetAccountId != null) {
      errors[RecurringField.targetAccount] = RecurringError.targetNotAllowed;
    }
    final String? categoryId = rule.categoryId;
    if (categoryId != null) {
      if (!categoryExists) {
        errors[RecurringField.category] = RecurringError.categoryInvalid;
      } else if (categoryArchived) {
        errors[RecurringField.category] = RecurringError.categoryArchived;
      }
    }
  }

  if (rule.intervalMonths < 1 || rule.intervalMonths > 12) {
    errors[RecurringField.interval] = RecurringError.intervalInvalid;
  }

  final bool validStartDate = _isValidCalendarDate(rule.startDate);
  if (!validStartDate) {
    errors[RecurringField.startDate] = RecurringError.startDateInvalid;
  } else if (creating &&
      rule.startDate.compareTo(WallClock.formatDate(now)) < 0) {
    errors[RecurringField.startDate] = RecurringError.startDatePast;
  }

  if (rule.anchorMonth < 1 || rule.anchorMonth > 12) {
    errors[RecurringField.anchorMonth] = RecurringError.anchorMonthInvalid;
  }
  if (rule.anchorDay < 1 || rule.anchorDay > 31) {
    errors[RecurringField.anchorDay] = RecurringError.anchorDayInvalid;
  }

  final String? endDate = rule.endDate;
  if (endDate != null &&
      (!_isValidCalendarDate(endDate) ||
          (validStartDate && endDate.compareTo(rule.startDate) < 0))) {
    errors[RecurringField.endDate] = RecurringError.endDateInvalid;
  }

  return errors;
}

/// Maps the first ordered validation error to the repository failure field.
String recurringFailureField(RecurringField field, RecurringError error) {
  return switch (field) {
    RecurringField.type => 'type',
    RecurringField.amount => 'amount',
    RecurringField.title => 'title',
    RecurringField.account =>
      error == RecurringError.accountArchived ? 'accountArchived' : 'account',
    RecurringField.targetAccount => switch (error) {
      RecurringError.targetArchived => 'targetAccountArchived',
      RecurringError.targetSameAsSource => 'targetSameAsSource',
      RecurringError.targetNotAllowed => 'targetNotAllowed',
      _ => 'targetAccount',
    },
    RecurringField.category => switch (error) {
      RecurringError.categoryArchived => 'categoryArchived',
      RecurringError.categoryNotAllowed => 'categoryNotAllowed',
      _ => 'category',
    },
    RecurringField.payee => 'payee',
    RecurringField.interval => 'intervalMonths',
    RecurringField.startDate => 'startDate',
    RecurringField.anchorMonth => 'anchorMonth',
    RecurringField.anchorDay => 'anchorDay',
    RecurringField.endDate => 'endDate',
  };
}

bool _isValidCalendarDate(String value) {
  if (!WallClock.isValidDate(value)) {
    return false;
  }
  final DateTime? parsed = DateTime.tryParse(value);
  return parsed != null && WallClock.formatDate(parsed) == value;
}
