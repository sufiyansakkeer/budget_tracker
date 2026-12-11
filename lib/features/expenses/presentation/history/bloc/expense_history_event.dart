import 'package:equatable/equatable.dart';

import '../../../domain/entities/expense_history_filter.dart';
import '../../../domain/entities/expense_history_sort.dart';

export '../../../domain/entities/expense_history_filter.dart';
export '../../../domain/entities/expense_history_sort.dart';

/// Events for the ExpenseHistoryBloc.
abstract class ExpenseHistoryEvent extends Equatable {
  const ExpenseHistoryEvent();

  @override
  List<Object?> get props => [];
}

/// Loads the initial history data (expenses + categories).
class ExpenseHistoryLoad extends ExpenseHistoryEvent {
  /// Shows this budget's expenses instead of the active budget's, for as
  /// long as the bloc lives (a budget's own Spent page).
  final String? budgetId;

  const ExpenseHistoryLoad({this.budgetId});
}

/// Refreshes history, preserving filters where appropriate.
class ExpenseHistoryRefresh extends ExpenseHistoryEvent {
  const ExpenseHistoryRefresh();
}

/// Updates the search query (debounced in the bloc).
class ExpenseHistorySearchChanged extends ExpenseHistoryEvent {
  final String query;

  const ExpenseHistorySearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

/// Applies a full filter set.
class ExpenseHistoryFilterChanged extends ExpenseHistoryEvent {
  final ExpenseHistoryFilter filter;

  const ExpenseHistoryFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}

/// Applies a sort option.
class ExpenseHistorySortChanged extends ExpenseHistoryEvent {
  final ExpenseSortOption sort;

  const ExpenseHistorySortChanged(this.sort);

  @override
  List<Object?> get props => [sort];
}

/// Loads the next page of expenses.
class ExpenseHistoryLoadMore extends ExpenseHistoryEvent {
  const ExpenseHistoryLoadMore();
}

/// Clears all active filters and search query.
class ExpenseHistoryClearFilters extends ExpenseHistoryEvent {
  const ExpenseHistoryClearFilters();
}

// ── Combined mode events ────────────────────────────────────────────────

/// Toggles between single-budget and combined view modes.
class ExpenseHistoryToggleViewMode extends ExpenseHistoryEvent {
  const ExpenseHistoryToggleViewMode();
}

/// Replaces the current budget selection in one step.
class ExpenseHistorySetBudgetSelection extends ExpenseHistoryEvent {
  final List<String> budgetIds;

  const ExpenseHistorySetBudgetSelection(this.budgetIds);

  @override
  List<Object?> get props => [budgetIds];
}

/// Applies the combined budget filter with the currently selected budgets.
/// At least one budget must be selected; emits an error message otherwise.
class ExpenseHistoryApplyCombinedView extends ExpenseHistoryEvent {
  const ExpenseHistoryApplyCombinedView();
}

/// Exits combined mode and returns to single-budget mode.
class ExpenseHistoryExitCombinedView extends ExpenseHistoryEvent {
  const ExpenseHistoryExitCombinedView();
}

/// Drops one expense from the list immediately, before the deletion has
/// reached the database. Sent when a swipe-to-delete row has finished its
/// exit animation so the row is gone in the same frame and the rows below
/// never jump; the refresh that follows the real delete confirms it.
class ExpenseHistoryExpenseRemoved extends ExpenseHistoryEvent {
  final String expenseId;

  const ExpenseHistoryExpenseRemoved(this.expenseId);

  @override
  List<Object?> get props => [expenseId];
}
