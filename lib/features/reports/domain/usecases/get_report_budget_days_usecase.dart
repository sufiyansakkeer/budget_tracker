import '../../../budget/domain/entities/budget_error.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../entities/report_budget_days.dart';

/// Reads a budget's days for Reports from the Safe to Spend engine: each
/// day's target from its first day to today (`GetDayTargetsUseCase`) and
/// the forecast (`GetSafeToSpendUseCase`). Read only; nothing is worked
/// out here. Null when the budget isn't running or its figures can't be
/// read.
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
    if (!entity.isRunning) return null;
    final targets = await dayTargets(budgetId, now);
    if (targets.isEmpty) return null;
    final days = targets.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return ReportBudgetDays(
      days: days,
      today: entity.today,
      endDate: entity.endDate,
      forecast: entity.forecast,
    );
  }
}
