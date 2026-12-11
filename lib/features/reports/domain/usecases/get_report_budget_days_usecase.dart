import '../../../budget/domain/entities/budget_error.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../entities/report_budget_days.dart';

/// Reads a budget's days for Reports from the Safe to Spend engine: each
/// day's target from its first day to today (`GetDayTargetsUseCase`) and
/// the forecast (`GetSafeToSpendUseCase`). Read only; nothing is worked
/// out here.
///
/// An ended budget is replayed by the same engine on its last day: the
/// engine runs it as it stood then, so its days carry the targets it
/// showed (with the set-asides known on that day), and its result now
/// gives the final balance. A budget that hasn't started has no days yet:
/// only the engine's result, for what it will start with. Null when its
/// figures can't be read.
class GetReportBudgetDaysUseCase {
  final Future<BudgetResult<SafeToSpendEntity>> Function(
    String budgetId,
    DateTime referenceDate,
  )
  safeToSpend;
  final Future<Map<DateTime, DayTarget>> Function(
    String budgetId,
    DateTime referenceDate,
  )
  dayTargets;

  const GetReportBudgetDaysUseCase({
    required this.safeToSpend,
    required this.dayTargets,
  });

  Future<ReportBudgetDays?> call(String budgetId, DateTime now) async {
    final result = await safeToSpend(budgetId, now);
    if (result is! BudgetSuccess<SafeToSpendEntity>) return null;
    final entity = result.data;
    if (entity.isRunning) {
      final days = await _days(budgetId, now);
      if (days == null) return null;
      return ReportBudgetDays(
        days: days,
        today: entity.today,
        endDate: entity.endDate,
        forecast: entity.forecast,
        safeToSpend: entity,
      );
    }
    if (entity.status == SafeToSpendStatus.notStarted) {
      return ReportBudgetDays(
        days: const [],
        today: entity.today,
        endDate: entity.endDate,
        safeToSpend: entity,
      );
    }
    if (entity.status != SafeToSpendStatus.periodEnded) return null;

    // Ended: the engine on the budget's last day, at noon so a clock near
    // midnight can't put it on another day.
    final end = entity.endDate;
    final lastDay = DateTime(end.year, end.month, end.day, 12);
    final days = await _days(budgetId, lastDay);
    if (days == null) return null;
    return ReportBudgetDays(
      days: days,
      today: DateTime(end.year, end.month, end.day),
      endDate: end,
      safeToSpend: entity,
    );
  }

  Future<List<DayTarget>?> _days(String budgetId, DateTime at) async {
    final targets = await dayTargets(budgetId, at);
    if (targets.isEmpty) return null;
    return targets.values.toList()..sort((a, b) => a.date.compareTo(b.date));
  }
}
