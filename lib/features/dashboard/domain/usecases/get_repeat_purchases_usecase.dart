import '../../../../core/dates/calendar_dates.dart';
import '../entities/recent_expense_entity.dart';
import '../entities/repeat_purchase.dart';
import '../repository/dashboard_repository.dart';

/// The expenses Home's "Record again" is worked out from: budget
/// [budgetId]'s expenses on the [RepeatPurchase.window] days before
/// [today], any order. Read-only.
class GetRepeatPurchasesUseCase {
  final DashboardRepository repository;

  GetRepeatPurchasesUseCase({required this.repository});

  Future<List<RecentExpenseEntity>> call({
    required String budgetId,
    required DateTime today,
  }) {
    final day = today.dateOnly;
    return repository.getExpensesBetween(
      budgetId: budgetId,
      start: day.addDays(-RepeatPurchase.window),
      end: day.addDays(-1),
    );
  }
}
