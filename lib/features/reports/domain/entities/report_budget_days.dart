import 'package:equatable/equatable.dart';

import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_forecast.dart';

/// The active budget's days as the Safe to Spend engine sees them, read
/// for Reports (C4 "Day by day" and the forecast). Read only: every figure
/// comes from the engine (`SafeToSpendCalculator.targetSeries` and its
/// forecast); Reports never works one out.
class ReportBudgetDays extends Equatable {
  /// Each day from the budget's first day to [today], oldest first.
  final List<DayTarget> days;

  /// The engine's today: the last of [days].
  final DateTime today;

  /// The budget's last day, for "free on 30 Dec".
  final DateTime endDate;

  /// Where spending is heading at the average of the finished days; null
  /// when the engine has none.
  final SafeToSpendForecast? forecast;

  const ReportBudgetDays({
    required this.days,
    required this.today,
    required this.endDate,
    this.forecast,
  });

  @override
  List<Object?> get props => [days, today, endDate, forecast];
}
