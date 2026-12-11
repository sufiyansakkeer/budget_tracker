import '../entities/expense_entity.dart';
import '../entities/expense_history_filter.dart';
import '../entities/expense_tag.dart';
import '../../../../core/dates/calendar_dates.dart';

/// Applies the active [ExpenseHistoryFilter] to a list of expenses.
///
/// All filters are combined with AND semantics. Returns a new list.
/// [tabPurchaseIds] are the expenses bought on a Pay later tab, for
/// [ExpenseKind.payLater].
///
/// The clauses are composed into one predicate and applied in a single pass:
/// evaluating them one at a time allocated a fresh list per active clause,
/// up to seven copies of the whole expense list on every recompute.
class FilterExpensesUseCase {
  const FilterExpensesUseCase();

  List<ExpenseEntity> call({
    required List<ExpenseEntity> expenses,
    required ExpenseHistoryFilter filter,
    Set<String> tabPurchaseIds = const {},
  }) {
    if (!filter.isActive) {
      return List.of(expenses);
    }

    final categoryId = filter.categoryId;
    final start = filter.dateFrom?.dateOnly;
    final end = filter.dateTo?.dateOnly;
    final minAmount = filter.minAmount;
    final maxAmount = filter.maxAmount;
    // Compared by [ExpenseTag.key] (no "#", case ignored), worked out
    // once, not once per expense.
    final tags = filter.tags.map(ExpenseTag.key).toList();
    final receiptOnly = filter.receiptOnly;
    final kind = filter.kind;

    bool matches(ExpenseEntity e) {
      if (kind == ExpenseKind.expenses && e.billId != null) return false;
      if (kind == ExpenseKind.bills && e.billId == null) return false;
      if (kind == ExpenseKind.payLater && !tabPurchaseIds.contains(e.id)) {
        return false;
      }
      // Budget starts and ends only; they aren't expenses.
      if (kind == ExpenseKind.budgets) return false;
      if (categoryId != null && e.categoryId != categoryId) return false;
      if (start != null || end != null) {
        final day = e.date.dateOnly;
        if (start != null && day.isBefore(start)) return false;
        if (end != null && day.isAfter(end)) return false;
      }
      if (minAmount != null && e.amount < minAmount) return false;
      if (maxAmount != null && e.amount > maxAmount) return false;
      if (tags.isNotEmpty) {
        final expenseTags = e.tags.map(ExpenseTag.key).toSet();
        if (!tags.every(expenseTags.contains)) return false;
      }
      if (receiptOnly &&
          (e.receiptImagePath == null || e.receiptImagePath!.isEmpty)) {
        return false;
      }
      return true;
    }

    return expenses.where(matches).toList();
  }
}
