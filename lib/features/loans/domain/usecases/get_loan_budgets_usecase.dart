import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../../dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import '../services/loan_budgets.dart';
import 'get_loans_usecase.dart';

/// Reads the loans and the budgets they can touch, for a form or a sheet to
/// show what a change does before it is saved.
class GetLoanBudgetsUseCase {
  final GetLoansUseCase _loans;
  final ManageBudgetUseCase _budgets;
  final GetSafeToSpendUseCase _safeToSpend;
  final DateTime Function() _clock;

  GetLoanBudgetsUseCase({
    required GetLoansUseCase loans,
    required ManageBudgetUseCase budgets,
    required GetSafeToSpendUseCase safeToSpend,
    DateTime Function()? clock,
  }) : _loans = loans,
       _budgets = budgets,
       _safeToSpend = safeToSpend,
       _clock = clock ?? DateTime.now;

  Future<LoanBudgets> call() async {
    final now = _clock();
    final budgets = await _budgets.getAll();
    final running = <String, SafeToSpendInput>{};
    for (final b in budgets) {
      if (!b.isActiveOn(now)) continue;
      final input = await _safeToSpend.inputFor(
        budgetId: b.id,
        referenceDate: now,
      );
      if (input != null) running[b.id] = input;
    }
    return LoanBudgets(
      today: now,
      loans: await _loans(referenceDate: now),
      budgets: budgets,
      running: running,
      activeId: await _budgets.activeBudgetId(),
    );
  }
}
