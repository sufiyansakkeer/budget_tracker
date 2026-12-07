import 'package:intl/intl.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';

/// The name a budget gets from its dates when nobody typed one (the spec,
/// §4.3). Onboarding, Home's "Create budget" and "Start next period" all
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
  static String next(BudgetEntity budget, DateTime start, DateTime end) =>
      budget.name.trim() == forPeriod(budget.startDate, budget.endDate)
      ? forPeriod(start, end)
      : budget.name;
}
