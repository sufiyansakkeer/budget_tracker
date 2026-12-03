import '../../../../core/currency/day_result.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';

/// One day of the budget as Reports shows it: the engine's target floored
/// for display, what was spent, and the result shown target − spent
/// ([DayResult], the rule Activity's day headers use too). Nothing is
/// worked out again: every figure is the engine's.
///
/// Compared by value, so a painter given a rebuilt list repaints only when
/// a figure changed.
class DayFigures {
  final DateTime date;
  final double spent;

  /// The day's target, floored to the digits shown.
  final double shownTarget;

  /// [shownTarget] − [spent]: left (today) or under when ≥ 0, over when < 0.
  final double difference;

  /// Today, still in progress.
  final bool isToday;

  const DayFigures({
    required this.date,
    required this.spent,
    required this.shownTarget,
    required this.difference,
    required this.isToday,
  });

  factory DayFigures.of(
    DayTarget day, {
    required String currency,
    required bool isToday,
  }) {
    final result = DayResult.of(
      target: day.target,
      spent: day.spent,
      currency: currency,
    );
    return DayFigures(
      date: day.date,
      spent: day.spent,
      shownTarget: result.shownTarget,
      difference: result.difference,
      isToday: isToday,
    );
  }

  bool get over => difference < 0;

  @override
  bool operator ==(Object other) =>
      other is DayFigures &&
      other.date == date &&
      other.spent == spent &&
      other.shownTarget == shownTarget &&
      other.difference == difference &&
      other.isToday == isToday;

  @override
  int get hashCode =>
      Object.hash(date, spent, shownTarget, difference, isToday);
}
