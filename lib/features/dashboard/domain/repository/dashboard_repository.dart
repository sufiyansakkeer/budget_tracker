import '../../../../core/domain/entities/budget_entity.dart';
import '../entities/committed_spending.dart';
import '../entities/recent_expense_entity.dart';

/// Contract for dashboard data operations.
abstract class DashboardRepository {
  /// Returns the most recent expenses up to [limit], optionally scoped to
  /// a single [budgetId].
  Future<List<RecentExpenseEntity>> getRecentExpenses({
    int limit = 5,
    DateTime? referenceDate,
    String? budgetId,
  });

  /// Every expense of budget [budgetId] on [day]'s calendar day (its time
  /// of day is ignored), oldest first by time of day, with no limit.
  Future<List<RecentExpenseEntity>> getExpensesOn({
    required String budgetId,
    required DateTime day,
  });

  /// Every expense of budget [budgetId] from [start]'s calendar day through
  /// [end]'s, whole days, in no particular order, with no limit.
  Future<List<RecentExpenseEntity>> getExpensesBetween({
    required String budgetId,
    required DateTime start,
    required DateTime end,
  });

  /// Committed spending (expenses with a `bill_id`) per budget id, for every
  /// budget in [budgets]: the period total uses calendar-day bounds of the
  /// budget's start and end, the today total covers [today]'s calendar day
  /// and is 0 when [today] is outside the period. Budgets without committed
  /// expenses map to [CommittedSpending.zero].
  Future<Map<String, CommittedSpending>> getCommittedSpending({
    required List<BudgetEntity> budgets,
    required DateTime today,
  });

  /// Discretionary spending (expenses without a `bill_id`) of budget
  /// [budgetId] per calendar day from [start] through [end], whole days.
  /// Days without spending are absent.
  Future<Map<DateTime, double>> getDailyDiscretionarySpending({
    required String budgetId,
    required DateTime start,
    required DateTime end,
  });
}
