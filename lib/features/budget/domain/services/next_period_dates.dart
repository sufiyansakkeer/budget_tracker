import 'dart:math' as math;

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';

/// The dates of the period that carries on from a budget ("Start new budget
/// period"). Pure date arithmetic, so the domain (the ended notice) and the
/// screens that start the next period work them out the same way.
abstract final class NextPeriodDates {
  /// The period after [budget]'s: from the day after it ends, for as many
  /// days. A budget that runs one calendar month from its start day (1–31
  /// Oct, 15 Oct–14 Nov) continues to the same day a month on instead, so
  /// 1–31 Oct is followed by 1–30 Nov, not 1 Nov–1 Dec.
  static ({DateTime start, DateTime end}) after(BudgetEntity budget) =>
      afterPeriod(budget.startDate, budget.endDate);

  /// [after] for a period given by its dates.
  static ({DateTime start, DateTime end}) afterPeriod(
    DateTime startDate,
    DateTime endDate,
  ) {
    final start = startDate.dateOnly;
    final end = endDate.dateOnly;
    final nextStart = end.addDays(1);
    final monthly = _monthOn(start).addDays(-1) == end;
    return (
      start: nextStart,
      end: monthly
          ? _monthOn(nextStart).addDays(-1)
          : nextStart.addDays(calendarDaysBetween(start, end)),
    );
  }

  /// The period [budget]'s next one runs if it starts on [today] instead:
  /// one month on for a budget of about a month (a calendar month from its
  /// start day, or 28 to 31 days: 1–30 Dec started again on 28 Dec runs to
  /// 27 Jan), else as many days as [budget] has.
  static ({DateTime start, DateTime end}) from(
    BudgetEntity budget,
    DateTime today,
  ) {
    final start = budget.startDate.dateOnly;
    final end = budget.endDate.dateOnly;
    final from = today.dateOnly;
    final days = calendarDaysBetween(start, end) + 1;
    final monthly =
        _monthOn(start).addDays(-1) == end || (days >= 28 && days <= 31);
    return (
      start: from,
      end: monthly
          ? _monthOn(from).addDays(-1)
          : from.addDays(calendarDaysBetween(start, end)),
    );
  }

  /// The same day of the next month, or its last day when shorter.
  static DateTime _monthOn(DateTime date) {
    final daysInNext = DateTime(date.year, date.month + 2, 0).day;
    return DateTime(date.year, date.month + 1, math.min(date.day, daysInNext));
  }
}
