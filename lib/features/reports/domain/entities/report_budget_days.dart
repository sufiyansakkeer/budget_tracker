import 'package:equatable/equatable.dart';

import '../../../../core/dates/calendar_dates.dart';

import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_forecast.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';

/// A budget's days as the Safe to Spend engine sees them, read for
/// Reports (Day by day, the forecast, a running budget's track and an
/// ended budget's outcome). Read only: every figure comes from the engine
/// (`SafeToSpendCalculator.targetSeries`, its forecast and its result);
/// Reports never works one out.
///
/// For a running budget the days run from its first day to today. For an
/// ended one they are replayed by the engine on its last day, so each
/// day's target is what the running budget would have shown with the
/// set-asides known then, and the last day's result is what was left.
class ReportBudgetDays extends Equatable {
  /// Each day from the budget's first day to [today], oldest first.
  final List<DayTarget> days;

  /// The engine's today: the last of [days]. For an ended budget, its
  /// last day.
  final DateTime today;

  /// The budget's last day, for "free on 30 Dec".
  final DateTime endDate;

  /// Where spending is heading at the average of the finished days; null
  /// when the engine has none, and always for an ended budget.
  final SafeToSpendForecast? forecast;

  /// The engine's result for the budget now: today's figures while it
  /// runs, its final balance once it has ended. Null in fixtures that only
  /// need the days.
  final SafeToSpendEntity? safeToSpend;

  const ReportBudgetDays({
    required this.days,
    required this.today,
    required this.endDate,
    this.forecast,
    this.safeToSpend,
  });

  /// Whether the budget has ended: its days are all finished, none is in
  /// progress.
  bool get ended => safeToSpend?.status == SafeToSpendStatus.periodEnded;

  /// Whether the budget hasn't started yet: no days, only what it will
  /// start with.
  bool get notStarted => safeToSpend?.status == SafeToSpendStatus.notStarted;

  /// The running budget's days from [start] to [end], for a stretch of
  /// other dates. Only when [start] is inside the budget, so every day of
  /// the stretch has a target; otherwise none, and the stretch shows its
  /// own daily columns.
  List<DayTarget> daysFor(DateTime start, DateTime end) {
    if (ended || days.isEmpty) return const [];
    final from = start.dateOnly;
    final to = end.dateOnly;
    if (from.isBefore(days.first.date.dateOnly)) return const [];
    return [
      for (final d in days)
        if (!d.date.isBefore(from) && !d.date.isAfter(to)) d,
    ];
  }

  @override
  List<Object?> get props => [days, today, endDate, forecast, safeToSpend];
}
