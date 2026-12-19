import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../budget/domain/entities/safe_to_spend/day_target.dart';

import '../../../../../core/domain/entities/budget_entity.dart';
import '../../../domain/entities/activity_extra.dart';
import '../../../domain/entities/expense_category.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../../domain/entities/expense_failure.dart';
import '../../../domain/entities/expense_history_summary.dart';
import '../../../domain/usecases/group_expenses_usecase.dart';
import '../../../domain/usecases/calculate_expense_summary_usecase.dart';
import '../../../domain/usecases/filter_expenses_usecase.dart';
import '../../../domain/usecases/get_categories_usecase.dart';
import '../../../domain/usecases/get_expenses_for_budgets_usecase.dart';
import '../../../domain/usecases/get_expenses_usecase.dart';
import '../../../domain/usecases/page_expenses_usecase.dart';
import '../../../domain/usecases/search_expenses_usecase.dart';
import '../../../domain/usecases/sort_expenses_usecase.dart';
import '../../../../budget/domain/repository/budget_repository.dart';
import '../../../../../core/events/refresh_bus.dart';
import 'expense_history_event.dart';
import 'expense_history_state.dart';
import '../../expense_failure_copy.dart';
import '../../../../../l10n/l10n.dart';

/// Manages the expense history screen: loading, search (debounced), filtering,
/// sorting, grouping, pagination, summary calculations, and combined
/// multi-budget view mode.
class ExpenseHistoryBloc
    extends Bloc<ExpenseHistoryEvent, ExpenseHistoryState> {
  /// Highest and lowest amount rank one list across every day; the other
  /// sorts keep the days.
  static bool isRankedSort(ExpenseSortOption sort) =>
      sort == ExpenseSortOption.highestAmount ||
      sort == ExpenseSortOption.lowestAmount;

  /// Shown when expenses or categories fail to load. The screen shows its
  /// own "couldn't refresh" line instead when a list is already on screen.
  static String get loadFailedMessage => L10n.current.activityLoadFailedMessage;

  final GetExpensesUseCase getExpensesUseCase;
  final GetExpensesForBudgetsUseCase getExpensesForBudgetsUseCase;
  final GetCategoriesUseCase getCategoriesUseCase;
  final SearchExpensesUseCase searchExpensesUseCase;
  final FilterExpensesUseCase filterExpensesUseCase;
  final SortExpensesUseCase sortExpensesUseCase;
  final CalculateExpenseSummaryUseCase calculateExpenseSummaryUseCase;
  final PageExpensesUseCase pageExpensesUseCase;
  final BudgetRepository budgetRepository;
  final GroupExpensesUseCase groupExpensesUseCase;

  /// The active budget's target per day (`GetDayTargetsUseCase`), for the
  /// day headers; null leaves them without rings.
  final Future<Map<DateTime, DayTarget>> Function(String budgetId)? dayTargets;

  /// Tab payments, budget starts/ends and tab names for the budgets on
  /// screen (`GetActivityExtrasUseCase`); null leaves Activity expenses only.
  final Future<ActivityExtras> Function(List<BudgetEntity> budgets)?
  activityExtras;

  /// Debounce window for search input.
  static const Duration searchDebounce = Duration(milliseconds: 300);

  Timer? _searchTimer;

  /// Ids already in `loadedExpenses`, so paging never duplicates a row.
  final Set<String> _loadedIds = <String>{};

  StreamSubscription<void>? _refreshSubscription;
  StreamSubscription<void>? _budgetSwitchSubscription;
  StreamSubscription<void>? _dayChangeSubscription;

  ExpenseHistoryBloc({
    required this.getExpensesUseCase,
    required this.getExpensesForBudgetsUseCase,
    required this.getCategoriesUseCase,
    required this.searchExpensesUseCase,
    required this.filterExpensesUseCase,
    required this.sortExpensesUseCase,
    required this.calculateExpenseSummaryUseCase,
    required this.pageExpensesUseCase,
    required this.budgetRepository,
    this.groupExpensesUseCase = const GroupExpensesUseCase(),
    this.dayTargets,
    this.activityExtras,
  }) : super(const ExpenseHistoryState()) {
    on<ExpenseHistoryLoad>(_onLoad);
    on<ExpenseHistoryRefresh>(_onRefresh);
    on<ExpenseHistorySearchChanged>(_onSearchChanged);
    on<ExpenseHistoryFilterChanged>(_onFilterChanged);
    on<ExpenseHistorySortChanged>(_onSortChanged);
    on<ExpenseHistoryLoadMore>(_onLoadMore);
    on<ExpenseHistoryClearFilters>(_onClearFilters);
    on<ExpenseHistoryToggleViewMode>(_onToggleViewMode);
    on<ExpenseHistorySetBudgetSelection>(_onSetBudgetSelection);
    on<ExpenseHistoryApplyCombinedView>(_onApplyCombinedView);
    on<ExpenseHistoryExitCombinedView>(_onExitCombinedView);
    on<ExpenseHistoryExpenseRemoved>(_onExpenseRemoved);

    // Auto-refresh when expenses change (created, updated, or deleted) so the
    // history, Dashboard, and Budget Engine stay in sync.
    _refreshSubscription = RefreshBuses.expenses.changes.listen((_) {
      if (!isClosed) {
        add(const ExpenseHistoryRefresh());
      }
    });

    // Reload when the active budget is switched so the history only shows
    // expenses belonging to the newly active budget.
    _budgetSwitchSubscription = RefreshBuses.budgets.changes.listen((_) {
      if (!isClosed) {
        add(const ExpenseHistoryRefresh());
      }
    });

    // "Today" and "Yesterday" headers and the date presets move at midnight.
    _dayChangeSubscription = RefreshBuses.day.changes.listen((_) {
      if (!isClosed) {
        add(const ExpenseHistoryRefresh());
      }
    });
  }

  /// Incremented by every load. Loads run concurrently (a bus refresh can
  /// arrive while a pull-to-refresh is in flight) and an older one finishing
  /// last would overwrite newer data and make the list flicker backwards, so
  /// a load only publishes its result if it is still the latest.
  int _loadToken = 0;

  /// The budget shown instead of the active one ([ExpenseHistoryLoad]'s
  /// budgetId); null follows the active budget.
  String? _pinnedBudgetId;

  @override
  Future<void> close() {
    _searchTimer?.cancel();
    _refreshSubscription?.cancel();
    _budgetSwitchSubscription?.cancel();
    _dayChangeSubscription?.cancel();
    return super.close();
  }

  // ── Load / Refresh ──────────────────────────────────────────────────

  Future<void> _onLoad(
    ExpenseHistoryLoad event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    _pinnedBudgetId = event.budgetId ?? _pinnedBudgetId;
    emit(state.copyWith(status: ExpenseHistoryStatus.loading));
    await _load(emit, showLoading: false);
  }

  Future<void> _onRefresh(
    ExpenseHistoryRefresh event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    await _load(emit, showLoading: true);
  }

  // ── Search / Filter / Sort ──────────────────────────────────────────

  Future<void> _onSearchChanged(
    ExpenseHistorySearchChanged event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    // The query is already in state: this is the debounced re-dispatch (or
    // a no-op edit), so apply it now. It must not arm another timer, or the
    // re-dispatch would re-arm itself every 300 ms for the life of the bloc
    // and keep resetting the list to its first page.
    if (state.query == event.query) {
      _searchTimer?.cancel();
      _recompute(emit, query: event.query);
      return;
    }

    // Publish the query immediately so the field and chips update, and
    // recompute the list once typing pauses.
    emit(state.copyWith(query: event.query));
    _searchTimer?.cancel();
    _searchTimer = Timer(searchDebounce, () {
      if (!isClosed) {
        add(ExpenseHistorySearchChanged(event.query));
      }
    });
  }

  Future<void> _onFilterChanged(
    ExpenseHistoryFilterChanged event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    _recompute(emit, filter: event.filter);
  }

  Future<void> _onSortChanged(
    ExpenseHistorySortChanged event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    _recompute(emit, sort: event.sort);
  }

  Future<void> _onLoadMore(
    ExpenseHistoryLoadMore event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    if (state.status == ExpenseHistoryStatus.loadingMore ||
        state.status == ExpenseHistoryStatus.loading ||
        !state.hasMore) {
      return;
    }

    emit(state.copyWith(status: ExpenseHistoryStatus.loadingMore));
    final page = pageExpensesUseCase(
      offset: state.loadedCount,
      items: state.visibleExpenses,
    );
    // Kept as a field rather than rebuilt per page: recreating it from the
    // loaded list made a full scroll quadratic in the number of expenses.
    final newItems = page.items
        .where((expense) => _loadedIds.add(expense.id))
        .toList();

    emit(
      state.copyWith(
        status: ExpenseHistoryStatus.loaded,
        loadedExpenses: [...state.loadedExpenses, ...newItems],
        loadedCount: page.offset,
        hasMore: page.hasMore,
      ),
    );
  }

  Future<void> _onClearFilters(
    ExpenseHistoryClearFilters event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    // A search still waiting on its debounce would bring the text back.
    _searchTimer?.cancel();
    _recompute(emit, query: '', filter: const ExpenseHistoryFilter());
  }

  // ── Combined mode events ────────────────────────────────────────────

  Future<void> _onToggleViewMode(
    ExpenseHistoryToggleViewMode event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    if (state.viewMode == ExpenseViewMode.combined) {
      // Switching back to single-budget mode
      emit(
        state.copyWith(
          viewMode: ExpenseViewMode.singleBudget,
          selectedBudgetIds: const [],
        ),
      );
      await _load(emit, showLoading: true);
    } else {
      // Entering combined mode: read the budgets afresh (names, amounts
      // and new budgets may have changed since) and keep the selection.
      if (!await _loadBudgets(emit)) return;
      emit(state.copyWith(viewMode: ExpenseViewMode.combined));
    }
  }

  Future<void> _onSetBudgetSelection(
    ExpenseHistorySetBudgetSelection event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    final known = state.allBudgets.map((b) => b.id).toSet();
    final next = event.budgetIds.where(known.contains).toList();
    emit(state.copyWith(selectedBudgetIds: next));
  }

  Future<void> _onApplyCombinedView(
    ExpenseHistoryApplyCombinedView event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    if (state.selectedBudgetIds.isEmpty) {
      emit(
        state.copyWith(
          status: ExpenseHistoryStatus.error,
          errorMessage: L10n.current.activitySelectOneBudget,
        ),
      );
      return;
    }

    emit(state.copyWith(status: ExpenseHistoryStatus.loading));

    final categoriesResult = await getCategoriesUseCase();
    List<ExpenseCategory> categories = const [];
    String? errorMessage;

    switch (categoriesResult) {
      case ExpenseSuccess(:final data):
        categories = data;
      case ExpenseError(:final failure):
        errorMessage = failure.shown(loadFailedMessage);
    }

    if (errorMessage != null) {
      emit(
        state.copyWith(
          status: ExpenseHistoryStatus.error,
          errorMessage: errorMessage,
        ),
      );
      return;
    }

    final expensesResult = await getExpensesForBudgetsUseCase(
      budgetIds: state.selectedBudgetIds,
    );

    List<ExpenseEntity> expenses = const [];
    switch (expensesResult) {
      case ExpenseSuccess(:final data):
        expenses = data;
      case ExpenseError(:final failure):
        errorMessage = failure.shown(loadFailedMessage);
    }

    if (errorMessage != null) {
      emit(
        state.copyWith(
          status: ExpenseHistoryStatus.error,
          errorMessage: errorMessage,
        ),
      );
      return;
    }

    final extras = await _extrasFor([
      for (final id in state.selectedBudgetIds) ?state.budgetMap[id],
    ]);

    emit(
      state.copyWith(
        status: ExpenseHistoryStatus.loaded,
        viewMode: ExpenseViewMode.combined,
        allExpenses: expenses,
        categories: categories,
        clearBudgetScope: true,
      ),
    );

    _recompute(emit, extras: extras);
  }

  Future<void> _onExitCombinedView(
    ExpenseHistoryExitCombinedView event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    _searchTimer?.cancel();
    emit(
      state.copyWith(
        viewMode: ExpenseViewMode.singleBudget,
        selectedBudgetIds: const [],
        // The screen clears its search field on exit; keep state in step so
        // the reloaded list is not silently filtered by invisible text.
        query: '',
      ),
    );
    await _load(emit, showLoading: true);
  }

  Future<void> _onExpenseRemoved(
    ExpenseHistoryExpenseRemoved event,
    Emitter<ExpenseHistoryState> emit,
  ) async {
    final id = event.expenseId;
    if (!state.allExpenses.any((e) => e.id == id)) return;
    final all = state.allExpenses.where((e) => e.id != id).toList();
    _loadedIds.remove(id);
    _recompute(emit, allExpenses: all, keepLoaded: true);
  }

  // ── Private helpers ─────────────────────────────────────────────────

  /// Loads all available budgets from the repository and stores them in state.
  /// Reads the budgets the combined view picks from. Returns false, with
  /// [ExpenseHistoryState.budgetsLoad] failed, when they can't be read.
  Future<bool> _loadBudgets(Emitter<ExpenseHistoryState> emit) async {
    emit(state.copyWith(budgetsLoad: BudgetsLoad.loading));
    final List<BudgetEntity> budgets;
    try {
      budgets = await budgetRepository.getAllBudgets();
    } catch (e) {
      debugPrint('[error] Loading budgets to view together: $e');
      emit(state.copyWith(budgetsLoad: BudgetsLoad.failed));
      return false;
    }
    final activeBudgets = budgets.where((b) => !b.isArchived).toList();
    final budgetMap = <String, BudgetEntity>{};
    for (final b in activeBudgets) {
      budgetMap[b.id] = b;
    }
    emit(
      state.copyWith(
        allBudgets: activeBudgets,
        budgetMap: budgetMap,
        budgetsLoad: BudgetsLoad.loaded,
      ),
    );
    return true;
  }

  /// Loads expenses and categories from the repository, then recomputes the
  /// visible list, summary, and first page.
  ///
  /// When in combined mode with selected budgets, reloads expenses for
  /// those budgets instead of the single active budget — so that the
  /// user's selection survives pull-to-refresh and budget-switch events.
  Future<void> _load(
    Emitter<ExpenseHistoryState> emit, {
    required bool showLoading,
  }) async {
    final token = ++_loadToken;
    if (showLoading) {
      emit(state.copyWith(status: ExpenseHistoryStatus.refreshing));
    }

    final isCombined =
        state.viewMode == ExpenseViewMode.combined &&
        state.selectedBudgetIds.isNotEmpty;

    // Determine which data source to use.
    String? budgetId;
    String? budgetName;
    String? budgetCurrency;
    List<ExpenseEntity> expenses = const [];
    Map<DateTime, DayTarget> targets = const {};
    var extras = ActivityExtras.empty;

    final categoriesResult = await getCategoriesUseCase();
    List<ExpenseCategory> categories = const [];
    String? errorMessage;

    switch (categoriesResult) {
      case ExpenseSuccess(:final data):
        categories = data;
      case ExpenseError(:final failure):
        errorMessage = failure.shown(loadFailedMessage);
    }

    if (isCombined) {
      // Combined mode — reload the budgets and the selected budgets'
      // expenses, so a refresh after a budget change shows its new name,
      // amounts and any new budget.
      await _loadBudgets(emit);
      final expensesResult = await getExpensesForBudgetsUseCase(
        budgetIds: state.selectedBudgetIds,
      );
      switch (expensesResult) {
        case ExpenseSuccess(:final data):
          expenses = data;
        case ExpenseError(:final failure):
          errorMessage ??= failure.shown(loadFailedMessage);
      }
      extras = await _extrasFor([
        for (final id in state.selectedBudgetIds) ?state.budgetMap[id],
      ]);
    } else {
      // Single-budget mode — scope to the active budget, or to the budget
      // this list was opened for.
      BudgetEntity? activeBudget;
      try {
        final activeBudgetId = await budgetRepository.getActiveBudgetId();
        final shownId = _pinnedBudgetId ?? activeBudgetId;
        activeBudget = shownId == null
            ? null
            : await budgetRepository.getBudgetById(shownId);
        // The pinned budget's page says which budget Today follows.
        String? elsewhere;
        if (_pinnedBudgetId != null &&
            activeBudgetId != null &&
            activeBudgetId != _pinnedBudgetId) {
          elsewhere = (await budgetRepository.getBudgetById(
            activeBudgetId,
          ))?.name;
        }
        emit(
          state.copyWith(
            activeBudgetName: elsewhere,
            clearActiveBudgetName: elsewhere == null,
          ),
        );
      } catch (e) {
        debugPrint('[error] Reading the active budget for expenses: $e');
        errorMessage ??= loadFailedMessage;
      }
      budgetId = activeBudget?.id;
      budgetName = activeBudget?.name;
      budgetCurrency = activeBudget?.currency;

      if (errorMessage == null && activeBudget != null) {
        targets = await _dayTargetsFor(activeBudget.id);
        extras = await _extrasFor([activeBudget]);
      }
      if (errorMessage == null) {
        final expensesResult = await getExpensesUseCase(budgetId: budgetId);
        switch (expensesResult) {
          case ExpenseSuccess(:final data):
            expenses = data;
          case ExpenseError(:final failure):
            errorMessage ??= failure.shown(loadFailedMessage);
        }
      }
    }

    // A newer load has started since; let it publish instead.
    if (token != _loadToken) return;

    if (errorMessage != null) {
      emit(
        state.copyWith(
          status: ExpenseHistoryStatus.error,
          errorMessage: errorMessage,
        ),
      );
      return;
    }

    // One emission: the freshly loaded rows go straight through search,
    // filter and sort. Emitting the raw list first would briefly publish a
    // "loaded" state with nothing visible, which flashes the empty state.
    // A refresh keeps every page the user has already scrolled through, so
    // the list never shrinks back to its first page and jumps.
    _recompute(
      emit,
      allExpenses: expenses,
      categories: categories,
      budgetId: budgetId,
      budgetName: budgetName,
      budgetCurrency: budgetCurrency,
      // No active budget any more (deleted): drop the old name.
      clearBudgetScope: isCombined || budgetId == null,
      keepLoaded: showLoading,
      dayTargets: targets,
      extras: extras,
    );
  }

  /// Best effort: without them Activity shows expenses only.
  Future<ActivityExtras> _extrasFor(List<BudgetEntity> budgets) async {
    final read = activityExtras;
    if (read == null || budgets.isEmpty) return ActivityExtras.empty;
    try {
      return await read(budgets);
    } catch (e) {
      debugPrint('[error] Reading tab payments and budget dates: $e');
      return ActivityExtras.empty;
    }
  }

  /// Best effort: without them the day headers show totals only.
  Future<Map<DateTime, DayTarget>> _dayTargetsFor(String budgetId) async {
    final read = dayTargets;
    if (read == null) return const {};
    try {
      return await read(budgetId);
    } catch (e) {
      debugPrint('[error] Reading day targets: $e');
      return const {};
    }
  }

  /// Recomputes the visible list, summary, and first page based on the current
  /// query, filter, and sort. Preserves the user's search/filter/sort state.
  /// What [filter] (and [query], by default the current search) would
  /// leave of the loaded expenses: how many, and every one of them, for the
  /// counts the Sort and filter sheet shows beside each choice.
  List<ExpenseEntity> matching(ExpenseHistoryFilter filter, {String? query}) {
    final searched = searchExpensesUseCase(
      expenses: state.allExpenses,
      categories: state.categories,
      query: query ?? state.query,
    );
    return filterExpensesUseCase(
      expenses: searched,
      filter: filter,
      tabPurchaseIds: state.extras.tabNameByExpense.keys.toSet(),
    );
  }

  void _recompute(
    Emitter<ExpenseHistoryState> emit, {
    String? query,
    ExpenseHistoryFilter? filter,
    ExpenseSortOption? sort,
    List<ExpenseEntity>? allExpenses,
    List<ExpenseCategory>? categories,
    String? budgetId,
    String? budgetName,
    String? budgetCurrency,
    bool clearBudgetScope = false,
    bool keepLoaded = false,
    Map<DateTime, DayTarget>? dayTargets,
    ActivityExtras? extras,
  }) {
    final nextExtras = extras ?? state.extras;
    final nextQuery = query ?? state.query;
    final nextFilter = filter ?? state.filter;
    final nextSort = sort ?? state.sort;
    final nextAll = allExpenses ?? state.allExpenses;
    final nextCategories = categories ?? state.categories;

    var visible = nextAll;
    visible = searchExpensesUseCase(
      expenses: visible,
      categories: nextCategories,
      query: nextQuery,
    );
    visible = filterExpensesUseCase(
      expenses: visible,
      filter: nextFilter,
      tabPurchaseIds: nextExtras.tabNameByExpense.keys.toSet(),
    );
    visible = sortExpensesUseCase(
      expenses: visible,
      categories: nextCategories,
      sort: nextSort,
    );
    // Paged in the order the screen shows them, so loading more only adds
    // rows below: by day (newest or oldest day first, the sort applied
    // within each day), or for an amount sort one list ranked across every
    // day (the spec: "One list, largest first").
    if (!isRankedSort(nextSort)) {
      visible = [
        for (final group in groupExpensesUseCase(visible, sort: nextSort))
          ...group.expenses,
      ];
    }

    final summary = calculateExpenseSummaryUseCase(visible);
    final summaryByCurrency = _summaryByCurrency(visible);

    // Refreshes re-slice as many rows as were already on screen (at least
    // one page); filter, sort and search changes start again from the top.
    final target = keepLoaded
        ? math.max(state.loadedExpenses.length, pageExpensesUseCase.pageSize)
        : pageExpensesUseCase.pageSize;
    final end = math.min(target, visible.length);
    final page = ExpensePage(
      items: visible.sublist(0, end),
      offset: end,
      hasMore: end < visible.length,
    );
    _loadedIds
      ..clear()
      ..addAll(page.items.map((expense) => expense.id));

    emit(
      state.copyWith(
        status: ExpenseHistoryStatus.loaded,
        query: nextQuery,
        filter: nextFilter,
        sort: nextSort,
        allExpenses: nextAll,
        categories: nextCategories,
        budgetId: budgetId,
        budgetName: budgetName,
        budgetCurrency: budgetCurrency,
        clearBudgetScope: clearBudgetScope,
        summaryByCurrency: summaryByCurrency,
        visibleExpenses: visible,
        pageExpenses: page.items,
        loadedExpenses: page.items,
        loadedCount: page.offset,
        hasMore: page.hasMore,
        summary: summary,
        dayTargets: dayTargets,
        extras: nextExtras,
        clearError: true,
      ),
    );
  }

  /// Per-currency summaries for a combined view that mixes currencies, from
  /// the same summary use case run on each currency's expenses; empty when
  /// every visible amount shares one currency.
  Map<String, ExpenseHistorySummary> _summaryByCurrency(
    List<ExpenseEntity> visible,
  ) {
    if (state.viewMode != ExpenseViewMode.combined) return const {};
    final byCurrency = <String, List<ExpenseEntity>>{};
    for (final e in visible) {
      final code = state.budgetMap[e.budgetId]?.currency;
      if (code == null) continue;
      (byCurrency[code] ??= []).add(e);
    }
    if (byCurrency.length < 2) return const {};
    final codes = byCurrency.keys.toList()..sort();
    return {
      for (final code in codes)
        code: calculateExpenseSummaryUseCase(byCurrency[code]!),
    };
  }
}
