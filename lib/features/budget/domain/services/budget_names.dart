import 'package:intl/intl.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';

/// The name a budget gets from its dates when nobody typed one (the spec,
/// §4.3). Onboarding, Home's "Create budget" and "Start new budget period" all
/// use it, so the same dates always give the same name.
abstract final class BudgetNames {
  static final DateFormat _month = DateFormat('MMMM');
  static final DateFormat _monthShort = DateFormat('MMM');

  /// 1. start and end in the same month and year: that month ("December");
  /// 2. else, 35 days or less ending on the 7th or earlier: the start's
  ///    month (5 Dec – 4 Jan gives "December");
  /// 3. else, 35 days or less: both months ("Dec–Jan");
  /// 4. else "Personal".
  static String forPeriod(DateTime start, DateTime end) {
    if (start.month == end.month && start.year == end.year) {
      return _month.format(start);
    }
    final span = calendarDaysBetween(start, end);
    if (span <= 35 && end.day <= 7) return _month.format(start);
    if (span <= 35) {
      return '${_monthShort.format(start)}–${_monthShort.format(end)}';
    }
    return 'Personal';
  }

  /// The next period's name: named from its own dates when [budget] still
  /// has the name its dates gave it ("November" → "December"), else the
  /// name it was given ("Household" stays "Household").
  ///
  /// A month name rolls on as a month name: when the new dates would give
  /// two months ("Dec–Jan" for 31 Dec – 29 Jan, or 28 Dec – 27 Jan when a
  /// period starts early), the period is named for the month that holds
  /// most of its days ("January"), so December is followed by January,
  /// never by a second "December" or by "Dec–Jan".
  static String next(BudgetEntity budget, DateTime start, DateTime end) =>
      nextName(budget.name, budget.startDate, budget.endDate, start, end);

  /// [next] for a budget given by its [name] and dates ([from] to [to]):
  /// the name its period after, [start] to [end], gets.
  static String nextName(
    String name,
    DateTime from,
    DateTime to,
    DateTime start,
    DateTime end,
  ) {
    final own = forPeriod(from, to);
    if (name.trim() != own) return name;
    final named = forPeriod(start, end);
    final wasMonth = own != 'Personal' && !own.contains('–');
    if (!wasMonth || !named.contains('–')) return named;
    return _month.format(_mostDays(start.dateOnly, end.dateOnly));
  }

  /// The first day of the month holding most of [start]..[end]'s days (the
  /// later month on a tie).
  static DateTime _mostDays(DateTime start, DateTime end) {
    var best = DateTime(start.year, start.month);
    var bestDays = 0;
    var month = DateTime(start.year, start.month);
    while (!month.isAfter(end)) {
      final next = DateTime(month.year, month.month + 1);
      final from = start.isAfter(month) ? start : month;
      final lastDay = next.addDays(-1);
      final to = end.isBefore(lastDay) ? end : lastDay;
      final days = calendarDaysBetween(from, to) + 1;
      if (days >= bestDays) {
        best = month;
        bestDays = days;
      }
      month = next;
    }
    return best;
  }
}
