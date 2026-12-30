import 'package:flutter/foundation.dart';

import '../../../core/di/injection.dart';
import '../../../core/domain/entities/budget_entity.dart';
import '../domain/services/loan_budgets.dart';
import '../domain/services/loan_ledger.dart';
import '../domain/usecases/carry_loans_usecase.dart';
import '../domain/usecases/get_loan_budgets_usecase.dart';
import '../domain/usecases/get_loans_usecase.dart';

/// What the budget screens need from loans, without each of them knowing
/// how loans are read: every loan for a figure, and the hand-over when one
/// period takes over from another.
abstract final class LoanAccess {
  /// Every loan, or null when they can't be read: a figure worked out
  /// without them would be wrong, so its screen says it can't.
  static Future<List<LoanLedger>?> read({DateTime? today}) async {
    if (!getIt.isRegistered<GetLoansUseCase>()) return const [];
    try {
      return await getIt<GetLoansUseCase>()(referenceDate: today);
    } catch (e) {
      debugPrint('[error] Reading loans for a budget: $e');
      return null;
    }
  }

  /// The budgets a loan can touch and their figures today, or null when
  /// they can't be read: what a change does is then not shown.
  static Future<LoanBudgets?> budgets() async {
    if (!getIt.isRegistered<GetLoanBudgetsUseCase>()) return null;
    try {
      return await getIt<GetLoanBudgetsUseCase>()();
    } catch (e) {
      debugPrint('[error] Reading budgets for a loan: $e');
      return null;
    }
  }

  /// [CarryLoansUseCase.call]. Runs inside the caller's transaction.
  static Future<CarriedLoans> carry(
    BudgetEntity period, {
    BudgetEntity? after,
    DateTime? movementsFrom,
    required DateTime today,
  }) async => getIt.isRegistered<CarryLoansUseCase>()
      ? await getIt<CarryLoansUseCase>()(
          period,
          after: after,
          movementsFrom: movementsFrom,
          today: today,
        )
      : CarriedLoans.none;

  /// [CarryLoansUseCase.undo]. Runs inside the caller's transaction.
  static Future<void> undo(
    CarriedLoans carried, {
    required String periodId,
    BudgetEntity? back,
  }) async {
    if (!getIt.isRegistered<CarryLoansUseCase>()) return;
    await getIt<CarryLoansUseCase>().undo(
      carried,
      periodId: periodId,
      back: back,
    );
  }
}
