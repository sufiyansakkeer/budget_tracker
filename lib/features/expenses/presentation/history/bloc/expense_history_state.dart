import 'package:equatable/equatable.dart';

import '../../../../budget/domain/entities/safe_to_spend/day_target.dart';

import '../../../../../core/domain/entities/budget_entity.dart';
import '../../../domain/entities/activity_extra.dart';
import '../../../domain/entities/expense_category.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../../domain/entities/expense_history_filter.dart';
import '../../../domain/entities/expense_history_sort.dart';
import '../../../domain/entities/expense_history_summary.dart';
import '../../../domain/entities/expense_tag.dart';
import '../../../domain/usecases/search_expenses_usecase.dart';

export '../../../domain/entities/expense_history_filter.dart';
export '../../../domain/entities/expense_history_sort.dart';

enum ExpenseHistoryStatus {
  initial,
  loading,
  loaded,
  loadingMore,
  refreshing,
  error,
}

/// View mode for the expense history screen.
enum ExpenseViewMode { singleBudget, combined }

/// Progress of reading the budgets the combined view picks from.
enum BudgetsLoad { notLoaded, loading, loaded, failed }

/// Immutable state for the ExpenseHistoryBloc.
class ExpenseHistoryState extends Equatable {
  final ExpenseHistoryStatus status;

  /// All expenses loaded from the repository (the full unfiltered set).
  final List<ExpenseEntity> allExpenses;

  /// Categories used to resolve category names/colors.
  final List<ExpenseCategory> categories;

  /// Active search query.
  final String query;

  /// Active filter.
  final ExpenseHistoryFilter filter;

  /// Active sort option.
  final ExpenseSortOption sort;

  /// The expenses currently visible (after search + filter + sort).
  final List<ExpenseEntity> visibleExpenses;

  /// The expenses returned for the current loaded page (pre-slicing).
  final List<ExpenseEntity> pageExpenses;

  /// Complete list of loaded expenses shown in the list (accumulated).
  final List<ExpenseEntity> loadedExpenses;

  /// Summary for the currently visible results.
  final ExpenseHistorySummary summary;

  /// Number of items already loaded (pagination offset).
  final int loadedCount;

  /// Whether more pages are available.
  final bool hasMore;

  /// The active budget id the history is scoped to (null = no active budget).
  final String? budgetId;

  /// Display name of the active budget the history is scoped to.
  final String? budgetName;

  /// Currency of the active budget the history is scoped to.
  final String? budgetCurrency;

  /// The active budget's name while the list shows another budget (a
  /// budget's own Spent page); null otherwise.
  final String? activeBudgetName;

  /// In a combined view whose budgets use more than one currency: the
  /// summary of the visible expenses per currency, since one total across
  /// currencies would mean nothing. Empty otherwise.
  final Map<String, ExpenseHistorySummary> summaryByCurrency;

  final String? errorMessage;

  // ── Combined mode fields ─────────────────────────────────────────────

  /// Current view mode (single budget or combined).
  final ExpenseViewMode viewMode;

  /// Budget IDs selected for the combined view.
  final List<String> selectedBudgetIds;

  /// All available (non-archived) budgets.
  final List<BudgetEntity> allBudgets;

  /// Map of budget ID to BudgetEntity for efficient lookup.
  final Map<String, BudgetEntity> budgetMap;

  /// The active budget's target for each day of its period so far, keyed
  /// by date, for the day headers' rings (single-budget view of a running
  /// budget only; empty otherwise).
  final Map<DateTime, DayTarget> dayTargets;

  /// Tab payments and budget starts/ends for the budgets on screen, and
  /// the tab each tab purchase went on.
  final ActivityExtras extras;

  /// Whether [allBudgets] has been read, so "no budgets" can be told apart
  /// from "couldn't read them".
  final BudgetsLoad budgetsLoad;

  const ExpenseHistoryState({
    this.status = ExpenseHistoryStatus.initial,
    this.allExpenses = const [],
    this.categories = const [],
    this.query = '',
    this.filter = const ExpenseHistoryFilter(),
    this.sort = ExpenseSortOption.newestFirst,
    this.visibleExpenses = const [],
    this.pageExpenses = const [],
    this.loadedExpenses = const [],
    this.summary = ExpenseHistorySummary.empty,
    this.loadedCount = 0,
    this.hasMore = false,
    this.budgetId,
    this.budgetName,
    this.budgetCurrency,
    this.activeBudgetName,
    this.summaryByCurrency = const {},
    this.errorMessage,
    this.viewMode = ExpenseViewMode.singleBudget,
    this.selectedBudgetIds = const [],
    this.allBudgets = const [],
    this.budgetMap = const {},
    this.dayTargets = const {},
    this.extras = ActivityExtras.empty,
    this.budgetsLoad = BudgetsLoad.notLoaded,
  });

  /// True when the list has been loaded and shows nothing. Refreshing and
  /// paging keep the current view, so they count as loaded here; otherwise
  /// every background refresh would swap the empty state for a blank list
  /// and back.
  bool get isEmpty =>
      visibleExpenses.isEmpty &&
      (status == ExpenseHistoryStatus.loaded ||
          status == ExpenseHistoryStatus.refreshing ||
          status == ExpenseHistoryStatus.loadingMore);

  ExpenseHistoryState copyWith({
    ExpenseHistoryStatus? status,
    List<ExpenseEntity>? allExpenses,
    List<ExpenseCategory>? categories,
    String? query,
    ExpenseHistoryFilter? filter,
    ExpenseSortOption? sort,
    List<ExpenseEntity>? visibleExpenses,
    List<ExpenseEntity>? pageExpenses,
    List<ExpenseEntity>? loadedExpenses,
    ExpenseHistorySummary? summary,
    int? loadedCount,
    bool? hasMore,
    String? budgetId,
    String? budgetName,
    String? budgetCurrency,
    String? activeBudgetName,
    bool clearActiveBudgetName = false,
    Map<String, ExpenseHistorySummary>? summaryByCurrency,
    bool clearBudgetScope = false,
    String? errorMessage,
    bool clearError = false,
    ExpenseViewMode? viewMode,
    List<String>? selectedBudgetIds,
    List<BudgetEntity>? allBudgets,
    Map<String, BudgetEntity>? budgetMap,
    Map<DateTime, DayTarget>? dayTargets,
    ActivityExtras? extras,
    BudgetsLoad? budgetsLoad,
  }) {
    return ExpenseHistoryState(
      status: status ?? this.status,
      allExpenses: allExpenses ?? this.allExpenses,
      categories: categories ?? this.categories,
      query: query ?? this.query,
      filter: filter ?? this.filter,
      sort: sort ?? this.sort,
      visibleExpenses: visibleExpenses ?? this.visibleExpenses,
      pageExpenses: pageExpenses ?? this.pageExpenses,
      loadedExpenses: loadedExpenses ?? this.loadedExpenses,
      summary: summary ?? this.summary,
      loadedCount: loadedCount ?? this.loadedCount,
      hasMore: hasMore ?? this.hasMore,
      budgetId: clearBudgetScope ? null : (budgetId ?? this.budgetId),
      budgetName: clearBudgetScope ? null : (budgetName ?? this.budgetName),
      budgetCurrency: clearBudgetScope
          ? null
          : (budgetCurrency ?? this.budgetCurrency),
      activeBudgetName: clearActiveBudgetName
          ? null
          : (activeBudgetName ?? this.activeBudgetName),
      summaryByCurrency: summaryByCurrency ?? this.summaryByCurrency,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      viewMode: viewMode ?? this.viewMode,
      selectedBudgetIds: selectedBudgetIds ?? this.selectedBudgetIds,
      allBudgets: allBudgets ?? this.allBudgets,
      budgetMap: budgetMap ?? this.budgetMap,
      dayTargets: dayTargets ?? this.dayTargets,
      extras: extras ?? this.extras,
      budgetsLoad: budgetsLoad ?? this.budgetsLoad,
    );
  }

  bool get isCombinedMode => viewMode == ExpenseViewMode.combined;

  /// The one currency every amount on screen is in: the active budget's, or
  /// in a combined view the shared currency of the selected budgets. When
  /// the selection mixes currencies but every visible expense shares one (a
  /// search, a filter, or a budget with no expenses), that one. Null only
  /// when the visible amounts really mix currencies.
  ///
  /// Falling back to null for the selection alone printed the summary and
  /// day totals with the default symbol (₹) above rows in another currency.
  String? get displayCurrency {
    if (!isCombinedMode) return budgetCurrency;
    final selected = {
      for (final id in selectedBudgetIds)
        if (budgetMap[id] != null) budgetMap[id]!.currency,
    };
    if (selected.length == 1) return selected.single;
    final visible = {
      for (final e in visibleExpenses) budgetMap[e.budgetId]?.currency,
    };
    if (visible.length == 1 && visible.single != null) return visible.single;
    return null;
  }

  /// A combined view of budgets in different currencies.
  bool get mixesCurrencies => summaryByCurrency.length > 1;

  /// The tags a "#" search matched among the shown expenses, with the
  /// app's "#" ("#work"), in the order they first appear; empty for any
  /// other search.
  List<String> get searchTags {
    if (SearchExpensesUseCase.tagQuery(query) == null) return const [];
    final seen = <String, String>{};
    for (final e in visibleExpenses) {
      final tag = SearchExpensesUseCase.matchedTag(e, query);
      if (tag != null) seen.putIfAbsent(ExpenseTag.key(tag), () => tag);
    }
    return [for (final t in seen.values) ExpenseTag.label(t)];
  }

  /// The tag of [expense] a "#" search matched, as shown ("work"), for its
  /// row; null for any other search.
  String? searchTagOf(ExpenseEntity expense) =>
      SearchExpensesUseCase.matchedTag(expense, query);

  /// The amount a number search looked for, when every shown expense
  /// matched by its amount (not by a name containing the number).
  double? get searchAmount {
    final value = SearchExpensesUseCase.amountQuery(query);
    if (value == null || visibleExpenses.isEmpty) return null;
    final all = visibleExpenses.every(
      (e) => SearchExpensesUseCase.matchesAmount(e, value),
    );
    return all ? value : null;
  }

  /// Compact label for selected budgets (e.g. "Food \u2022 Travel \u2022 Shopping +2").
  String get selectedBudgetsLabel {
    if (selectedBudgetIds.isEmpty) return '';
    final names = selectedBudgetIds
        .map((id) => budgetMap[id]?.name ?? id)
        .toList();
    if (names.length <= 3) return names.join(' \u2022 ');
    return '${names.sublist(0, 3).join(' \u2022 ')} +${names.length - 3}';
  }

  @override
  List<Object?> get props => [
    status,
    allExpenses,
    categories,
    query,
    filter,
    sort,
    visibleExpenses,
    pageExpenses,
    loadedExpenses,
    summary,
    loadedCount,
    hasMore,
    budgetId,
    budgetName,
    budgetCurrency,
    activeBudgetName,
    summaryByCurrency,
    errorMessage,
    viewMode,
    selectedBudgetIds,
    allBudgets,
    budgetMap,
    dayTargets,
    extras,
    budgetsLoad,
  ];
}
