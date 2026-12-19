import '../entities/expense_entity.dart';
import '../entities/expense_failure.dart';
import '../../../../l10n/l10n.dart';
import '../repository/expense_repository.dart';

/// Loads a single expense by id.
class GetExpenseByIdUseCase {
  final ExpenseRepository repository;

  GetExpenseByIdUseCase({required this.repository});

  Future<ExpenseResult<ExpenseEntity>> call(String id) async {
    try {
      final expense = await repository.getExpenseById(id);
      if (expense == null) {
        return ExpenseError(
          ExpenseFailure(
            type: ExpenseErrorType.notFound,
            message: L10n.current.expenseNotFound,
          ),
        );
      }
      return ExpenseSuccess(expense);
    } catch (e) {
      return ExpenseError(
        ExpenseFailure(
          type: ExpenseErrorType.databaseFailure,
          message: 'Failed to load expense: ${e.toString()}',
        ),
      );
    }
  }
}
