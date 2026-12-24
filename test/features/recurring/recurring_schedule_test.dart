import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/features/recurring/domain/recurring_rule.dart';
import 'package:saldovo/features/recurring/domain/recurring_schedule.dart';
import 'package:saldovo/features/recurring/domain/recurring_status.dart';
import 'package:saldovo/features/transactions/domain/transaction.dart';

RecurringRule _rule({
  String nextDueDate = '2026-12-31',
  String? endDate,
  bool paused = false,
}) {
  return RecurringRule(
    id: 'rule-1',
    type: TransactionType.expense,
    amountCents: 2500,
    accountId: 'account-1',
    title: 'Miete',
    intervalMonths: 1,
    startDate: '2026-01-31',
    anchorMonth: 1,
    anchorDay: 31,
    endDate: endDate,
    nextDueDate: nextDueDate,
    paused: paused,
  );
}

void main() {
  group('recurrence candidates', () {
    test('ignore candidates before start_date and keep anchor month/day', () {
      expect(
        firstRecurringDateOnOrAfter(
          '2026-12-10',
          startDate: '2026-12-10',
          anchorMonth: 1,
          anchorDay: 31,
          intervalMonths: 1,
        ),
        '2026-12-31',
      );
      expect(
        firstRecurringDateOnOrAfter(
          '2026-12-10',
          startDate: '2026-12-10',
          anchorMonth: 1,
          anchorDay: 5,
          intervalMonths: 1,
        ),
        '2027-01-05',
      );
      expect(
        firstRecurringDateOnOrAfter(
          '2026-02-01',
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          intervalMonths: 1,
        ),
        '2026-02-28',
      );
    });

    test('clamps to month length without drifting across years', () {
      String next(String current, int interval) {
        return nextRecurringDate(
          current,
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          intervalMonths: interval,
        );
      }

      expect(next('2026-01-31', 1), '2026-02-28');
      expect(next('2026-02-28', 1), '2026-03-31');
      expect(next('2026-03-31', 1), '2026-04-30');
      expect(next('2026-04-30', 1), '2026-05-31');
      expect(next('2027-12-31', 1), '2028-01-31');
      expect(next('2028-01-31', 1), '2028-02-29');
      expect(next('2028-02-29', 1), '2028-03-31');
    });

    test('supports intervals 1, 2, 3, 6 and 12 without drift', () {
      String anchorDate(int interval) => nextRecurringDate(
        '2026-01-31',
        startDate: '2026-01-31',
        anchorMonth: 1,
        anchorDay: 31,
        intervalMonths: interval,
      );

      expect(anchorDate(1), '2026-02-28');
      expect(anchorDate(2), '2026-03-31');
      expect(anchorDate(3), '2026-04-30');
      expect(anchorDate(6), '2026-07-31');
      expect(anchorDate(12), '2027-01-31');

      expect(
        nextRecurringDate(
          '2026-07-31',
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          intervalMonths: 6,
        ),
        '2027-01-31',
      );
      expect(
        nextRecurringDate(
          '2026-04-30',
          startDate: '2026-01-31',
          anchorMonth: 1,
          anchorDay: 31,
          intervalMonths: 3,
        ),
        '2026-07-31',
      );
    });

    test(
      'leap day anchor clamps to Feb 28 and returns Feb 29 on leap years',
      () {
        expect(
          nextRecurringDate(
            '2027-02-28',
            startDate: '2024-02-29',
            anchorMonth: 2,
            anchorDay: 29,
            intervalMonths: 12,
          ),
          '2028-02-29',
        );
        expect(
          nextRecurringDate(
            '2028-02-29',
            startDate: '2024-02-29',
            anchorMonth: 2,
            anchorDay: 29,
            intervalMonths: 12,
          ),
          '2029-02-28',
        );
      },
    );

    test('respects inclusive end_date derivation', () {
      expect(
        isRecurringEnded(nextDueDate: '2026-12-31', endDate: '2026-12-31'),
        isFalse,
      );
      expect(
        isRecurringEnded(nextDueDate: '2027-01-31', endDate: '2026-12-31'),
        isTrue,
      );
      expect(
        isRecurringEnded(nextDueDate: '2027-01-31', endDate: null),
        isFalse,
      );
    });
  });

  group('schedule recalculation', () {
    test(
      'plan change picks earliest candidate >= today, >= start and > handled',
      () {
        expect(
          nextDueDateAfterPlanChange(
            today: '2026-12-24',
            startDate: '2026-01-31',
            anchorMonth: 1,
            anchorDay: 31,
            intervalMonths: 1,
            lastHandledDate: '2026-11-30',
          ),
          '2026-12-31',
        );
        expect(
          nextDueDateAfterPlanChange(
            today: '2026-12-24',
            startDate: '2026-01-31',
            anchorMonth: 1,
            anchorDay: 31,
            intervalMonths: 1,
            lastHandledDate: '2026-12-31',
          ),
          '2027-01-31',
        );
        expect(
          nextDueDateAfterPlanChange(
            today: '2026-12-24',
            startDate: '2027-03-15',
            anchorMonth: 3,
            anchorDay: 15,
            intervalMonths: 3,
            lastHandledDate: null,
          ),
          '2027-03-15',
        );
        expect(
          nextDueDateAfterPlanChange(
            today: '2026-12-24',
            startDate: '2026-01-31',
            anchorMonth: 1,
            anchorDay: 31,
            intervalMonths: 3,
            lastHandledDate: null,
          ),
          '2027-01-31',
        );
      },
    );

    test(
      'content-only edit keeps next_due_date, schedule edit recalculates',
      () {
        final RecurringRule existing = _rule(
          nextDueDate: '2026-10-31',
          endDate: '2027-12-31',
        );
        final DateTime now = DateTime(2026, 12, 24, 12);

        final RecurringRule contentEdit = applyRecurringRuleEdit(
          existing: existing,
          edited: existing.copyWith(
            title: 'Neue Miete',
            amountCents: 30000,
            nextDueDate: '2030-01-01',
          ),
          now: now,
        );
        expect(contentEdit.nextDueDate, '2026-10-31');
        expect(contentEdit.title, 'Neue Miete');
        expect(contentEdit.amountCents, 30000);

        final RecurringRule scheduleEdit = applyRecurringRuleEdit(
          existing: existing,
          edited: existing.copyWith(
            intervalMonths: 2,
            anchorDay: 15,
            nextDueDate: '2030-01-01',
          ),
          now: DateTime(2026, 12, 24),
        );
        expect(scheduleEdit.nextDueDate, '2027-01-15');
        expect(scheduleEdit.startDate, existing.startDate);
      },
    );

    test(
      'status derives ended before paused and pause reason from archives',
      () {
        expect(
          recurringRuleStatus(
            _rule(nextDueDate: '2027-01-31', endDate: '2026-12-31'),
          ),
          RecurringRuleStatus.ended,
        );
        expect(
          recurringRuleStatus(
            _rule(
              nextDueDate: '2026-12-31',
              endDate: '2026-12-31',
              paused: true,
            ),
          ),
          RecurringRuleStatus.paused,
        );
        expect(recurringRuleStatus(_rule()), RecurringRuleStatus.active);
        expect(
          recurringPauseReason(
            rule: _rule(paused: true),
            accountArchived: true,
            targetAccountArchived: false,
            categoryArchived: false,
          ),
          RecurringPauseReason.accountArchived,
        );
        expect(
          recurringPauseReason(
            rule: _rule(paused: true),
            accountArchived: false,
            targetAccountArchived: false,
            categoryArchived: true,
          ),
          RecurringPauseReason.categoryArchived,
        );
        expect(
          recurringPauseReason(
            rule: _rule(paused: true),
            accountArchived: false,
            targetAccountArchived: false,
            categoryArchived: false,
          ),
          isNull,
        );
        expect(
          recurringPauseReason(
            rule: _rule(paused: false),
            accountArchived: true,
            targetAccountArchived: false,
            categoryArchived: false,
          ),
          isNull,
        );
      },
    );
  });
}
