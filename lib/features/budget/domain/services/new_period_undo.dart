import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../bills/domain/repository/bill_repository.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/repository/expense_repository.dart';

/// What the Undo of a just-started budget period does with the expenses
/// added to it since. Undo deletes the new period (or moves a planned one
/// back), and deleting a budget deletes its expenses: the user's own
/// expenses must never go with it.
///
/// They move to the budget Undo restores, when that budget (as restored)
/// covers each one's date. When there is no such budget (Home's first
/// budget, or one restored that has ended), Undo changes nothing and says
/// why ([NewPeriodUndo.refused]): an expense moved into a budget that
/// doesn't cover its date would be counted by no budget.
abstract final class NewPeriodUndo {
  /// Said when Undo is refused.
  static const String refused =
      'You’ve added expenses to it. Delete the budget from Plan if you need '
      'to.';

  /// The expenses on [budgetId] that aren't in [known] (the ones the start
  /// put there itself, or that were there before it).
  static Future<List<ExpenseEntity>> addedTo(
    ExpenseRepository expenses,
    String budgetId, {
    Set<String> known = const {},
  }) async => [
    for (final e in await expenses.getExpenses(budgetId: budgetId))
      if (!known.contains(e.id)) e,
  ];

  /// Whether [target], the budget Undo restores (with its restored dates),
  /// covers every one of [added]: each dated inside its period. True when
  /// nothing was added; false with no [target].
  static bool fits(List<ExpenseEntity> added, BudgetEntity? target) {
    if (added.isEmpty) return true;
    if (target == null) return false;
    final start = target.startDate.dateOnly;
    final end = target.endDate.dateOnly;
    return added.every((e) {
      final day = e.date.dateOnly;
      return !day.isBefore(start) && !day.isAfter(end);
    });
  }

  /// Moves [added] to [targetId]; call it after Undo has put the bill links
  /// back. A bill payment keeps its `bill_id` when its bill is linked to
  /// [targetId] again (the occurrence it settled is set aside there), and
  /// becomes plain spending otherwise, as any move does.
  static Future<void> moveTo(
    ExpenseRepository expenses,
    BillRepository bills,
    List<ExpenseEntity> added,
    String targetId,
  ) async {
    for (final e in added) {
      final billId = e.billId;
      final keep =
          billId != null &&
          (await bills.getBillById(billId))?.budgetId == targetId;
      await expenses.updateExpense(
        e.copyWith(budgetId: targetId),
        keepBillId: keep,
      );
    }
  }
}
