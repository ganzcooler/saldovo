import 'recurring_rule.dart';

String _two(int value) => value.toString().padLeft(2, '0');

String _four(int value) => value.toString().padLeft(4, '0');

String _formatDate(DateTime date) {
  return '${_four(date.year)}-${_two(date.month)}-${_two(date.day)}';
}

DateTime _parseDate(String value) {
  return DateTime.utc(
    int.parse(value.substring(0, 4)),
    int.parse(value.substring(5, 7)),
    int.parse(value.substring(8, 10)),
  );
}

String _addOneDay(String date) {
  final DateTime parsed = _parseDate(date);
  return _formatDate(DateTime.utc(parsed.year, parsed.month, parsed.day + 1));
}

String _maxDate(String a, String b) => a.compareTo(b) >= 0 ? a : b;

/// Earliest recurrence candidate on or after [date].
///
/// Candidates derive from the anchor (`startDate` year, [anchorMonth],
/// [anchorDay]) plus `k × intervalMonths`. Candidates before [startDate] are
/// ignored. The anchor day is clamped to the target month length without
/// drifting the anchor itself.
String firstRecurringDateOnOrAfter(
  String date, {
  required String startDate,
  required int anchorMonth,
  required int anchorDay,
  required int intervalMonths,
}) {
  if (intervalMonths < 1) {
    throw ArgumentError.value(intervalMonths, 'intervalMonths');
  }
  if (anchorMonth < 1 || anchorMonth > 12) {
    throw ArgumentError.value(anchorMonth, 'anchorMonth');
  }
  if (anchorDay < 1 || anchorDay > 31) {
    throw ArgumentError.value(anchorDay, 'anchorDay');
  }
  final String threshold = _maxDate(date, startDate);
  final DateTime thresholdDate = _parseDate(threshold);
  final int startYear = int.parse(startDate.substring(0, 4));
  final int anchorAbsMonth = startYear * 12 + (anchorMonth - 1);
  final int thresholdAbsMonth =
      thresholdDate.year * 12 + (thresholdDate.month - 1);
  int k = thresholdAbsMonth <= anchorAbsMonth
      ? 0
      : (thresholdAbsMonth - anchorAbsMonth) ~/ intervalMonths;
  while (true) {
    final int candidateAbsMonth = anchorAbsMonth + k * intervalMonths;
    final int year = candidateAbsMonth ~/ 12;
    final int month = candidateAbsMonth % 12 + 1;
    final int daysInMonth = DateTime.utc(year, month + 1, 0).day;
    final int day = anchorDay > daysInMonth ? daysInMonth : anchorDay;
    final String candidate = _formatDate(DateTime.utc(year, month, day));
    if (candidate.compareTo(threshold) >= 0) {
      return candidate;
    }
    k++;
  }
}

/// Returns the next occurrence candidate strictly after [currentDate].
///
/// Candidates derive from the anchor (`startDate` year, [anchorMonth],
/// [anchorDay]) plus `k × intervalMonths`. The anchor day is clamped to the
/// target month length without drifting the anchor itself.
String nextRecurringDate(
  String currentDate, {
  required String startDate,
  required int anchorMonth,
  required int anchorDay,
  required int intervalMonths,
}) {
  return firstRecurringDateOnOrAfter(
    _addOneDay(currentDate),
    startDate: startDate,
    anchorMonth: anchorMonth,
    anchorDay: anchorDay,
    intervalMonths: intervalMonths,
  );
}

/// Earliest future candidate for a plan change or resume.
///
/// The result is `>= today`, `>= startDate` and strictly after
/// [lastHandledDate] when present. Already handled occurrences are therefore
/// never recreated.
String nextDueDateAfterPlanChange({
  required String today,
  required String startDate,
  required int anchorMonth,
  required int anchorDay,
  required int intervalMonths,
  String? lastHandledDate,
}) {
  String threshold = _maxDate(today, startDate);
  if (lastHandledDate != null) {
    threshold = _maxDate(threshold, _addOneDay(lastHandledDate));
  }
  return firstRecurringDateOnOrAfter(
    threshold,
    startDate: startDate,
    anchorMonth: anchorMonth,
    anchorDay: anchorDay,
    intervalMonths: intervalMonths,
  );
}

/// Whether a rule has reached or passed its inclusive `end_date`.
bool isRecurringEnded({required String nextDueDate, String? endDate}) {
  return endDate != null && nextDueDate.compareTo(endDate) > 0;
}

/// Whether an edit touches the recurring schedule rather than content only.
bool recurringScheduleChanged(RecurringRule a, RecurringRule b) {
  return a.intervalMonths != b.intervalMonths ||
      a.anchorMonth != b.anchorMonth ||
      a.anchorDay != b.anchorDay ||
      a.endDate != b.endDate;
}

/// Applies a rule edit while preserving lifecycle state and immutability.
///
/// Content-only edits leave `next_due_date` untouched. Schedule changes apply
/// only to future occurrences and recalculate `next_due_date` from [now].
RecurringRule applyRecurringRuleEdit({
  required RecurringRule existing,
  required RecurringRule edited,
  required DateTime now,
}) {
  final String nextDueDate = recurringScheduleChanged(existing, edited)
      ? nextDueDateAfterPlanChange(
          today: _formatDate(now),
          startDate: existing.startDate,
          anchorMonth: edited.anchorMonth,
          anchorDay: edited.anchorDay,
          intervalMonths: edited.intervalMonths,
          lastHandledDate: existing.lastHandledDate,
        )
      : existing.nextDueDate;
  return edited.copyWith(
    startDate: existing.startDate,
    nextDueDate: nextDueDate,
    lastHandledDate: existing.lastHandledDate,
    paused: existing.paused,
    deletedAt: existing.deletedAt,
  );
}
