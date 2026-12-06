import '../entities/recent_expense_entity.dart';
import '../repository/dashboard_repository.dart';

/// Every expense of one budget on one day, oldest first, with no limit:
/// Home's today rows (the recent-expenses read stops at a few). Read-only.
class GetTodayExpensesUseCase {
  final DashboardRepository repository;

  GetTodayExpensesUseCase({required this.repository});

  Future<List<RecentExpenseEntity>> call({
    required String budgetId,
    required DateTime day,
  }) {
    return repository.getExpensesOn(budgetId: budgetId, day: day);
  }
}
