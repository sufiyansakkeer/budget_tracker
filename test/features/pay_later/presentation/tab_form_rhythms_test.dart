import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import 'package:monivo/features/pay_later/presentation/bloc/tab_form_rhythms.dart';

import '../../../helpers/pay_later_fixtures.dart';

/// The spec's dates (today Wed 9 Dec 2026): each is the settle-up
/// something bought today lands on.
void main() {
  final today = DateTime(2026, 12, 9);

  group('dueFor', () {
    test('a new tab anchored today: the next settle-up, never today', () {
      expect(
        TabFormRhythms.dueFor(EveryDays(days: 7, anchor: today), today),
        DateTime(2026, 12, 16),
      );
      expect(
        TabFormRhythms.dueFor(EveryDays(days: 15, anchor: today), today),
        DateTime(2026, 12, 24),
      );
      expect(
        TabFormRhythms.dueFor(EveryDays(days: 10, anchor: today), today),
        DateTime(2026, 12, 19),
      );
      expect(
        TabFormRhythms.dueFor(const MonthlyDay(day: 9), today),
        DateTime(2027, 1, 9),
      );
      expect(TabFormRhythms.dueFor(const OnDemand(), today), isNull);
    });

    test("Ravi's canteen keeps its 30 Nov periods", () {
      final anchor = DateTime(2026, 11, 30);
      expect(
        TabFormRhythms.dueFor(EveryDays(days: 15, anchor: anchor), today),
        DateTime(2026, 12, 15),
      );
      expect(
        TabFormRhythms.dueFor(EveryDays(days: 7, anchor: anchor), today),
        DateTime(2026, 12, 14),
      );
      expect(
        TabFormRhythms.dueFor(const MonthlyDay(day: 15), today),
        DateTime(2026, 12, 15),
      );
    });

    test('the second date for the sheet; none for a picked date', () {
      final r = EveryDays(days: 10, anchor: today);
      expect(
        TabFormRhythms.after(r, DateTime(2026, 12, 19)),
        DateTime(2026, 12, 29),
      );
      expect(
        TabFormRhythms.after(
          ManualDate(nextSettleDate: DateTime(2026, 12, 22)),
          DateTime(2026, 12, 22),
        ),
        isNull,
      );
    });
  });

  test('anchorFor and monthDayFor keep an edited tab going', () {
    final ravi = EveryDays(days: 15, anchor: DateTime(2026, 11, 30));
    expect(TabFormRhythms.anchorFor(null, today), today);
    expect(TabFormRhythms.anchorFor(ravi, today), DateTime(2026, 11, 30));
    expect(
      TabFormRhythms.anchorFor(const MonthlyDay(day: 31), today),
      DateTime(2026, 11, 30),
    );
    expect(TabFormRhythms.anchorFor(const OnDemand(), today), today);
    expect(TabFormRhythms.monthDayFor(null, today), 9);
    expect(TabFormRhythms.monthDayFor(ravi, today), 15);
    expect(TabFormRhythms.monthDayFor(const MonthlyDay(day: 31), today), 31);
    expect(TabFormRhythms.monthDayFor(const OnDemand(), today), 9);
  });

  test('labels and ordinals', () {
    expect(TabFormRhythms.label(const OnDemand()), 'When asked');
    expect(
      TabFormRhythms.label(EveryDays(days: 7, anchor: today)),
      'Every week',
    );
    expect(
      TabFormRhythms.label(EveryDays(days: 1, anchor: today)),
      'Every day',
    );
    expect(
      TabFormRhythms.label(EveryDays(days: 15, anchor: today)),
      'Every 15 days',
    );
    expect(
      TabFormRhythms.label(const MonthlyDay(day: 9)),
      'Every month on the 9th',
    );
    expect(
      TabFormRhythms.useLabel(EveryDays(days: 10, anchor: today)),
      'Use every 10 days',
    );
    expect(TabFormRhythms.useLabel(const ManualDate()), 'Use this date');
    expect(
      [1, 2, 3, 4, 11, 12, 13, 21, 22, 23, 31].map(TabFormRhythms.ordinal),
      [
        '1st',
        '2nd',
        '3rd',
        '4th',
        '11th',
        '12th',
        '13th',
        '21st',
        '22nd',
        '23rd',
        '31st',
      ],
    );
  });

  group('overdueWarning', () {
    PurchaseLine line(String id, DateTime day, double owes) => PurchaseLine(
      expense: payLaterExpense(id, amount: owes).copyWith(date: day),
      paid: 0,
      owes: owes,
      status: PurchaseStatus.unpaid,
      period: null,
    );

    final purchases = [
      line('a', DateTime(2026, 11, 30), 570),
      line('b', DateTime(2026, 12, 2), 390),
      line('c', DateTime(2026, 12, 9), 120),
    ];

    test("weekly on Ravi's anchor makes 30 Nov to 6 Dec overdue", () {
      expect(
        TabFormRhythms.overdueWarning(
          EveryDays(days: 7, anchor: DateTime(2026, 11, 30)),
          purchases,
          today,
        ),
        'Purchases from 30 Nov to 6 Dec would be overdue since Mon 7 Dec.',
      );
    });

    test('nothing past its settle-up: no warning', () {
      expect(
        TabFormRhythms.overdueWarning(
          EveryDays(days: 15, anchor: DateTime(2026, 11, 30)),
          purchases,
          today,
        ),
        isNull,
      );
    });

    test('paid purchases never warn', () {
      expect(
        TabFormRhythms.overdueWarning(
          EveryDays(days: 7, anchor: DateTime(2026, 11, 30)),
          [line('a', DateTime(2026, 11, 30), 0)],
          today,
        ),
        isNull,
      );
    });
  });

  test('reminder: the first settle-up whose reminder day is not past', () {
    final weekly = EveryDays(days: 7, anchor: today);
    expect(TabFormRhythms.reminder(weekly, today, 1), (
      fireDay: DateTime(2026, 12, 15),
      settleUp: DateTime(2026, 12, 16),
    ));
    // A week before the first settle-up is today: still ahead.
    expect(TabFormRhythms.reminder(weekly, today, 7), (
      fireDay: today,
      settleUp: DateTime(2026, 12, 16),
    ));
    expect(
      TabFormRhythms.reminder(EveryDays(days: 2, anchor: today), today, 7),
      (fireDay: DateTime(2026, 12, 10), settleUp: DateTime(2026, 12, 17)),
    );
    expect(TabFormRhythms.reminder(const OnDemand(), today, 0), isNull);
    expect(TabFormRhythms.offsetWords(1), 'the day before');
    expect(TabFormRhythms.offsetWords(0), 'on the day');
  });
}
