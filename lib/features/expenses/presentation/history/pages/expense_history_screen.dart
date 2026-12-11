import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/constants/app_motion.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/feedback/app_haptics.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/theme/line_tokens.dart';
import '../../../../../core/widgets/app_money.dart';
import '../../../../../core/widgets/app_snack.dart';
import '../../../../../core/widgets/app_state_switcher.dart';
import '../../../../../core/widgets/info_content.dart';
import '../../../../../core/widgets/info_icon.dart';
import '../../../../../core/widgets/loading_skeleton.dart';
import '../../../domain/entities/activity_extra.dart';
import '../../../domain/entities/expense_category.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../../domain/entities/expense_group.dart';
import '../../../domain/entities/expense_tag.dart';
import '../../../domain/usecases/calculate_expense_summary_usecase.dart';
import '../../../domain/usecases/group_expenses_usecase.dart';
import '../../bloc/expense_bloc.dart';
import '../../bloc/expense_event.dart';
import '../../bloc/expense_state.dart';
import '../bloc/expense_history_bloc.dart';
import '../bloc/expense_history_event.dart';
import '../bloc/expense_history_state.dart';
import '../activity_copy.dart';
import '../widgets/activity_extra_row.dart';
import '../widgets/activity_header.dart';
import '../widgets/active_filter_chips.dart';
import '../widgets/budget_info_bottom_sheet.dart';
import '../widgets/budget_selection_sheet.dart';
import '../widgets/expense_group_header.dart';
import '../widgets/expense_history_empty_state.dart';
import '../widgets/expense_history_error_widget.dart';
import '../widgets/expense_history_item.dart';
import '../widgets/expense_search_bar.dart';
import '../widgets/loading_more_indicator.dart';
import '../widgets/quick_filter_chips.dart';
import '../../widgets/expense_actions_sheet.dart';
import '../../widgets/expense_undo.dart';
import '../../widgets/move_expense_sheet.dart';
import '../../widgets/paid_bill.dart';
import '../widgets/summary_card.dart';
import '../widgets/spending_parts.dart';
import '../spending_view.dart';
import '../../../../reports/domain/entities/category_analytics.dart';
import '../../../../reports/presentation/bloc/reports_bloc.dart';
import '../../../../reports/presentation/bloc/reports_event.dart';
import '../../../../reports/presentation/bloc/reports_state.dart';
import '../../../../reports/presentation/widgets/category_ranking.dart';
import '../../../../reports/presentation/widgets/day_by_day_chart.dart';
import '../../../../reports/presentation/widgets/day_figures.dart';
import '../../../../reports/presentation/widgets/report_copy.dart';
import '../../../../reports/presentation/widgets/report_export_action.dart';
import '../../../../reports/presentation/widgets/report_headline.dart';
import '../../../../reports/presentation/widgets/report_sheets.dart';
import '../../../../../core/theme/line_type.dart';
import 'package:go_router/go_router.dart';
import '../widgets/swipe_to_delete.dart';
import '../../quick_add/add_copy.dart';
import '../../widgets/delete_expense_dialog.dart';
import '../widgets/activity_status.dart';
import '../widgets/sort_filter_sheet.dart';
import '../../../../dashboard/presentation/line/home_sheets.dart'
    show SheetAction, TitledSheet;
import '../../quick_add/quick_add_sheet.dart';
import '../../../../currency_converter/presentation/widgets/convert_sheet.dart';
import '../../../../budget/presentation/widgets/active_budget_selector.dart';
import '../../../../../core/domain/entities/budget_entity.dart';
import '../../../../../core/widgets/fade_slide_in.dart';
import '../../../../../core/navigation/push_unique.dart';
import '../../../../../core/dates/calendar_dates.dart';
import '../../../../../core/dates/date_range_format.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/widgets/app_page_body.dart';
import '../../../../../core/widgets/app_window.dart';
import '../../../../../core/di/injection.dart';
import '../../pages/expense_details_screen.dart';
import '../../../../pay_later/domain/entities/purchase_change_impact.dart';
import '../../../../pay_later/presentation/widgets/purchase_impact_dialog.dart';

/// Spending, the dock's second tab: the expenses grouped two ways, By day
/// and By category, under one title, one budget line and one search.
///
/// By day is the list with search, filters, sorting, day grouping,
/// pagination, swipe-to-delete, pull-to-refresh and the combined
/// multi-budget view, with the day-by-day chart folded above it. By
/// category ranks where the money went, each category with its amount,
/// share, bar and change against the stretch before, and its expenses
/// under it; a category's row opens By day showing only it. Search works
/// on both. Changing tab fades the part under the tabs out over 80 ms and
/// in over 120 ms, as the dock's tabs do.
///
/// One scroll view: the title, the budget menu (where the combined view
/// lives), search and chips scroll away with the list, so the expenses get
/// the screen. The summary is a line of type, not a card.
///
/// On a wide window (the spec's list and details, Material 3's list-detail
/// layout): from 840 dp at under 1.5× text the list is a 400 dp pane and
/// the picked expense's details fill the pane beside it; the newest
/// expense is picked on arrival, and tapping a row picks it instead of
/// opening a screen. Beside the rail at other widths and text sizes there
/// is one pane, and a tapped row's details replace the list in it, with
/// Back. On a phone a row opens the details screen, as before.
class ExpenseHistoryScreen extends StatefulWidget {
  /// The details pane's own bloc; the app's by default.
  final ExpenseBloc Function()? createDetailsBloc;

  /// A budget's own Spent page: this budget's expenses under an app bar
  /// named after it, with Back, whatever budget is active. Null is the
  /// Spending tab, which follows the active budget.
  final String? budgetId;

  /// The Spending tab's view, from the link (`/app/expenses?view=…`). A
  /// new link moves to its view, and choosing a view updates the link.
  final SpendingView view;

  const ExpenseHistoryScreen({
    super.key,
    this.createDetailsBloc,
    this.budgetId,
    this.view = SpendingView.byDay,
  });

  @override
  State<ExpenseHistoryScreen> createState() => _ExpenseHistoryScreenState();
}

class _ExpenseHistoryScreenState extends State<ExpenseHistoryScreen>
    with TickerProviderStateMixin {
  /// Whether this is the Spending tab, with its two views (not a budget's
  /// own Spent page).
  bool get _spending => widget.budgetId == null;

  /// The view on screen, and the one being moved to.
  late SpendingView _view = widget.view;
  late SpendingView _targetView = widget.view;

  /// Drives the tabs' mark.
  late final TabController _tabs;

  /// The part under the tabs: 1 shown, 0 faded out while the view changes.
  late final AnimationController _viewFade;

  /// Bumped by each view change, so a newer one wins over one in flight.
  int _viewToken = 0;

  /// Whether "Day by day" is open above the list.
  bool _foldOpen = false;

  /// The kind being shared ("PDF") while the file is made.
  String? _exporting;

  final TextEditingController _searchController = TextEditingController();
  final GroupExpensesUseCase _groupExpensesUseCase =
      const GroupExpensesUseCase();
  final ScrollController _scrollController = ScrollController();

  // Grouping cache so the list is not regrouped on every rebuild.
  List<ExpenseEntity>? _groupSource;
  ExpenseSortOption? _groupSort;
  List<ExpenseGroup> _groups = const [];

  /// Rows that entered the list with the latest data change, in display
  /// order. Only these play the slide-in: rows that merely scroll into view
  /// or arrive with a "load more" page render immediately, so the list never
  /// shows blank rows while the user is flinging.
  Map<String, int> _entering = const {};
  List<ExpenseEntity>? _enteringSource;
  List<ExpenseEntity>? _enteringVisible;
  Set<String> _knownIds = const {};

  /// The search, filter, sort and budget the known rows were listed under:
  /// rows a change of these brings into view are not new data.
  Object? _enteringCriteria;

  /// Last filter/sort/query the list was built for, to scroll back to the
  /// top when they change so the user never lands mid-way through a
  /// different list.
  ExpenseHistoryFilter? _builtFilter;

  /// The search field is open (blueprint: a search button in the header).
  bool _searching = false;

  /// While the search is shown, Back closes it first (its query too), as
  /// on the app's other layered screens; the next Back leaves Activity.
  LocalHistoryEntry? _searchEntry;

  void _openSearch() {
    setState(() => _searching = true);
    _holdSearchOnBack();
  }

  void _holdSearchOnBack() {
    if (_searchEntry != null || !mounted) return;
    final route = ModalRoute.of(context);
    if (route == null) return;
    final entry = LocalHistoryEntry(
      onRemove: () {
        _searchEntry = null;
        if (mounted) _endSearch();
      },
    );
    _searchEntry = entry;
    route.addLocalHistoryEntry(entry);
  }

  /// The search's back arrow: the same as the first Back.
  void _closeSearch() {
    final entry = _searchEntry;
    if (entry != null) {
      entry.remove();
    } else {
      _endSearch();
    }
  }

  void _endSearch() {
    _searchController.clear();
    context.read<ExpenseHistoryBloc>().add(
      const ExpenseHistorySearchChanged(''),
    );
    setState(() => _searching = false);
  }

  // ── Wide windows: the list and the picked expense's details ────────────

  /// The expense the details pane shows; the first row when none is
  /// picked or the picked one is no longer listed.
  String? _pickedId;

  /// The row drawn as picked in this build (two panes only).
  String? _shownPickId;

  /// An expense the pane let go of (deleted) while the list may still show
  /// it: never picked again until it leaves the list (or Undo brings it
  /// back after that).
  String? _goneId;

  /// While a tapped row's details replace the list in a single pane: Back
  /// (the system's too) takes this entry off the route and the list
  /// returns.
  LocalHistoryEntry? _detailsEntry;

  /// The list's subtree keeps its state (scroll, search field) when the
  /// layout changes around it.
  final GlobalKey _listKey = GlobalKey(debugLabel: 'activityList');

  /// A row was tapped: a phone opens its screen; a wide window picks it.
  void _openExpense(String id) {
    if (AppWindow.widthOf(context) == WindowWidth.compact) {
      context.pushUnique('/app/expenses/$id');
      return;
    }
    setState(() => _pickedId = id);
    if (!AppWindow.listAndDetails(context)) _showDetailsAlone();
  }

  void _showDetailsAlone() {
    if (_detailsEntry != null) return;
    final route = ModalRoute.of(context);
    if (route == null) return;
    final entry = LocalHistoryEntry(
      onRemove: () {
        _detailsEntry = null;
        if (mounted) setState(() {});
      },
    );
    _detailsEntry = entry;
    route.addLocalHistoryEntry(entry);
  }

  /// Back from the details to the list.
  void _closeDetailsAlone() => _detailsEntry?.remove();

  /// The details pane let go of its expense (deleted, or gone).
  void _onDetailsClosed(String id) {
    setState(() {
      _pickedId = null;
      _goneId = id;
    });
    _closeDetailsAlone();
  }

  /// The expenses in the order the list draws them.
  List<ExpenseEntity> _shownInOrder(ExpenseHistoryState state) {
    if (ExpenseHistoryBloc.isRankedSort(state.sort)) {
      return state.loadedExpenses;
    }
    return [for (final g in _groupsFor(state)) ...g.expenses];
  }

  ExpenseSortOption? _builtSort;
  String? _builtQuery;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: SpendingView.values.length,
      vsync: this,
      initialIndex: widget.view.index,
      animationDuration: AppMotion.standard,
    )..addListener(_onTabChanged);
    _viewFade = AnimationController(vsync: this, value: 1);
    context.read<ExpenseHistoryBloc>().add(
      ExpenseHistoryLoad(budgetId: widget.budgetId),
    );
    _scrollController.addListener(_onScroll);
    // By category's comparison and Share follow the active budget's period.
    if (_spending) {
      context.read<ReportsBloc?>()?.add(const ReportsBudgetPeriodSelected());
    }
  }

  @override
  void didUpdateWidget(covariant ExpenseHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.view != oldWidget.view && widget.view != _targetView) {
      _showView(widget.view);
    }
  }

  /// A tapped tab: show its view.
  void _onTabChanged() {
    final view = SpendingView.values[_tabs.index];
    if (view != _targetView) _showView(view);
  }

  /// Moves to [to]: the part under the tabs fades out over [AppMotion.navOut]
  /// on [AppMotion.lineIn], the view changes, then it fades in over
  /// [AppMotion.navIn] on [AppMotion.lineOut]; a change made meanwhile turns
  /// it round from where it is. Reduced motion swaps at once.
  ///
  /// By category lists every category, so it drops a category filter;
  /// [category] (a category's row) opens By day showing only that one.
  Future<void> _showView(SpendingView to, {String? category}) async {
    final token = ++_viewToken;
    _targetView = to;
    if (_tabs.index != to.index) _tabs.animateTo(to.index);
    final reduced = AppMotion.isReduced(context);
    if (!reduced && _view != to) {
      await _viewFade.animateTo(
        0,
        duration: AppMotion.navOut,
        curve: AppMotion.lineIn,
      );
      if (!mounted || token != _viewToken) return;
    }
    final bloc = context.read<ExpenseHistoryBloc>();
    final filter = bloc.state.filter;
    if (category != null) {
      if (filter.categoryId != category) {
        bloc.add(
          ExpenseHistoryFilterChanged(filter.copyWithCategory(category)),
        );
      }
    } else if (to == SpendingView.byCategory && filter.categoryId != null) {
      bloc.add(ExpenseHistoryFilterChanged(filter.copyWithCategory(null)));
    }
    if (_view != to) setState(() => _view = to);
    // Keep the link on the view in view, so a second link to the same
    // view still opens it after the user has moved away.
    if (to != widget.view) {
      GoRouter.maybeOf(context)?.go(AppRouter.spendingLocation(to));
    }
    if (reduced) {
      _viewFade.value = 1;
    } else {
      await _viewFade.animateTo(
        1,
        duration: AppMotion.navIn,
        curve: AppMotion.lineOut,
      );
    }
  }

  @override
  void dispose() {
    _tabs
      ..removeListener(_onTabChanged)
      ..dispose();
    _viewFade.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    for (final n in _binNudges.values) {
      n.dispose();
    }
    super.dispose();
  }

  void _onScroll() {
    final bloc = context.read<ExpenseHistoryBloc>();
    if (!bloc.state.hasMore) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      bloc.add(const ExpenseHistoryLoadMore());
    }
  }

  List<ExpenseGroup> _groupsFor(ExpenseHistoryState state) {
    if (!identical(_groupSource, state.loadedExpenses) ||
        _groupSort != state.sort) {
      _groupSource = state.loadedExpenses;
      _groupSort = state.sort;
      _groups = _groupExpensesUseCase(state.loadedExpenses, sort: state.sort);
    }
    return _groups;
  }

  /// Works out which rows are new since the previous list. A page appended
  /// by "load more" leaves [ExpenseHistoryState.visibleExpenses] untouched,
  /// so its rows are treated as already known, and so are the first list's.
  /// So are the rows a new search, filter, sort or budget lists: only a
  /// real change to the data (an expense added or restored) moves rows in,
  /// never a keystroke in the search field.
  void _trackEntering(ExpenseHistoryState state) {
    if (identical(_enteringSource, state.loadedExpenses)) return;
    final loaded = state.loadedExpenses;
    final ids = <String>{for (final e in loaded) e.id};
    final isPagination =
        _enteringVisible != null &&
        identical(_enteringVisible, state.visibleExpenses);
    final criteria = (state.query, state.filter, state.sort, state.budgetId);
    final criteriaChanged =
        _enteringCriteria != null && _enteringCriteria != criteria;
    // The first list is the page itself arriving, not new rows: it shows
    // in place. Only rows that join a list already on screen move in.
    final isFirstList = _enteringSource == null;
    if (isPagination || isFirstList || criteriaChanged) {
      _entering = const {};
    } else {
      var i = 0;
      _entering = {
        for (final e in loaded)
          if (!_knownIds.contains(e.id) &&
              !_comingBack.containsKey(e.id) &&
              !_tinted.contains(e.id))
            e.id: i++,
      };
    }
    _knownIds = ids;
    _enteringSource = loaded;
    _enteringVisible = state.visibleExpenses;
    _enteringCriteria = criteria;
  }

  /// Scrolls to the top when the list is about to show different content
  /// (a new filter, sort or search), never on a plain refresh.
  void _resetScrollIfCriteriaChanged(ExpenseHistoryState state) {
    final changed =
        _builtFilter != null &&
        (_builtFilter != state.filter ||
            _builtSort != state.sort ||
            _builtQuery != state.query);
    _builtFilter = state.filter;
    _builtSort = state.sort;
    _builtQuery = state.query;
    if (changed) {
      // Called from build; move the scroll view once the frame is laid out.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    }
  }

  /// Cached id → category lookup, rebuilt only when the list identity
  /// changes. A linear scan per row is cheap but runs on every row of every
  /// rebuild; the state already keeps a map for budgets.
  List<ExpenseCategory>? _categoriesSource;
  Map<String, ExpenseCategory> _categoryById = const {};

  ExpenseCategory? _findCategory(List<ExpenseCategory> categories, String id) {
    if (!identical(_categoriesSource, categories)) {
      _categoriesSource = categories;
      _categoryById = {for (final c in categories) c.id: c};
    }
    return _categoryById[id];
  }

  /// "Sort and filter" (spec §3.3 item 1): one sheet with live counts;
  /// Close keeps the old filters.
  Future<void> _openSortFilter() async {
    final bloc = context.read<ExpenseHistoryBloc>();
    final state = bloc.state;
    final now = DateTime.now();
    final budget = state.isCombinedMode
        ? null
        : state.budgetMap[state.budgetId];
    var first = budget?.startDate;
    if (first == null) {
      for (final e in state.allExpenses) {
        if (first == null || e.date.isBefore(first)) first = e.date;
      }
    }
    // One entry per tag, case and a stored "#" ignored; the first
    // spelling stays.
    final byKey = <String, String>{};
    for (final e in state.allExpenses) {
      for (final t in e.tags) {
        byKey.putIfAbsent(ExpenseTag.key(t), () => ExpenseTag.shown(t));
      }
    }
    final tags = byKey.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final result = await SortFilterSheet.show(
      context,
      filter: state.filter,
      sort: state.sort,
      categories: [
        for (final c in state.categories)
          if (!c.isArchived) c,
      ],
      matching: bloc.matching,
      first: first ?? now.addDays(-30),
      today: now,
      tags: tags,
      currency: _filterCurrency(state),
    );
    if (result == null || !mounted) return;
    if (result.filter != state.filter) {
      bloc.add(ExpenseHistoryFilterChanged(result.filter));
    }
    if (result.sort != state.sort) {
      bloc.add(ExpenseHistorySortChanged(result.sort));
    }
  }

  /// The currency the amount filter is in: the budget's, or the one every
  /// selected budget shares. Null when the selection mixes currencies: the
  /// bounds then apply to each amount in its own currency.
  String? _filterCurrency(ExpenseHistoryState state) {
    if (!state.isCombinedMode) return state.budgetCurrency;
    final codes = {
      for (final id in state.selectedBudgetIds) state.budgetMap[id]?.currency,
    };
    return codes.length == 1 ? codes.single : null;
  }

  /// Swipes per expense, part of its row's key: a row that comes back (its
  /// delete failed) needs a fresh swipe, not the one already folded away.
  final Map<String, int> _swipes = {};

  /// Bumped when a swipe passes the point where letting go asks, so that
  /// row's bin nudges.
  final Map<String, ValueNotifier<int>> _binNudges = {};

  /// Swiped rows the user confirmed through the payments dialog, so their
  /// delete offers no Undo.
  final Set<String> _confirmedDeletes = {};

  /// Expenses whose Undo is restoring them on this list, by id.
  final Map<String, ExpenseEntity> _comingBack = {};

  /// Rows back from an Undo that tint as they reappear (this frame only;
  /// the tint plays on).
  final Set<String> _tinted = {};

  /// Once a restore has landed and the list has read it again: a row back
  /// on the list tints for 200 ms in place of a notice (a screen reader
  /// has heard "Lunch ₹120 is back"); one the search or filters hide says
  /// so in a notice.
  Future<void> _settleBack(ScaffoldMessengerState messenger) async {
    if (_comingBack.isEmpty) return;
    final history = context.read<ExpenseHistoryBloc>();
    bool listed(ExpenseHistoryState s) =>
        s.allExpenses.any((e) => _comingBack.containsKey(e.id));
    var state = history.state;
    if (!listed(state)) {
      try {
        state = await history.stream
            .firstWhere(listed)
            .timeout(const Duration(seconds: 3));
      } on TimeoutException {
        state = history.state;
      } on StateError {
        state = history.state;
      }
    }
    if (!mounted) return;
    final present = {for (final e in state.allExpenses) e.id};
    final shown = {for (final e in state.visibleExpenses) e.id};
    final back = [
      for (final MapEntry(key: id, value: e) in _comingBack.entries)
        if (present.contains(id)) e,
    ];
    if (back.isEmpty) return;
    _comingBack.removeWhere((id, _) => present.contains(id));
    final inSight = [
      for (final e in back)
        if (shown.contains(e.id)) e.id,
    ];
    final hidden = [
      for (final e in back)
        if (!shown.contains(e.id))
          (title: _titleOf(e), amount: e.amount, currency: _currencyOf(e)),
    ];
    if (inSight.isNotEmpty) {
      setState(() => _tinted.addAll(inSight));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tinted.removeAll(inSight);
      });
    }
    if (hidden.isNotEmpty && messenger.mounted) {
      AppSnack.showOn(messenger, AddCopy.back(hidden));
    }
  }

  /// Deletes an expense the user has said to delete, and lets the notice
  /// offer "Undo". [undoable] is false for a tab purchase whose delete the
  /// user confirmed in the payments question (it moved payment money),
  /// which offers no Undo.
  ///
  /// The row is dropped from the list first so it is gone in the same frame;
  /// the real delete follows and its refresh confirms the list. Undo
  /// restores the expense: back on the list it tints in place
  /// ([_settleBack]).
  void _deleteWithUndo(ExpenseEntity expense, {bool undoable = true}) {
    final expenseBloc = context.read<ExpenseBloc?>();
    if (expenseBloc == null) return;
    _swipes[expense.id] = (_swipes[expense.id] ?? 0) + 1;
    context.read<ExpenseHistoryBloc>().add(
      ExpenseHistoryExpenseRemoved(expense.id),
    );
    expenseBloc.add(ExpenseDelete(expense.id, undoable: undoable));
  }

  /// The budget a move from the actions is heading to and the expense as
  /// it was, for "Moved to … · Undo".
  ({String name, ExpenseEntity original})? _moving;

  /// Expenses whose delete is being checked or confirmed right now.
  final Set<String> _deleteChecks = {};

  /// Before deleting [expense]: a tab purchase with payment money on it
  /// says where that money goes and asks. Null when the delete must not
  /// happen (cancelled, its payments couldn't be checked, or a delete of
  /// it is already being checked); otherwise whether the delete may offer
  /// Undo.
  Future<bool?> _askBeforeDelete(
    ExpenseBloc expenseBloc,
    ExpenseEntity expense, {
    Offset? origin,
  }) async {
    // A second swipe or long-press while the first is still checking (or
    // its dialog is open) must not start another delete.
    if (!_deleteChecks.add(expense.id)) return null;
    try {
      return await _checkPaymentsBeforeDelete(
        expenseBloc,
        expense,
        origin: origin,
      );
    } finally {
      _deleteChecks.remove(expense.id);
    }
  }

  /// A tab purchase with payments keeps its own question (where the
  /// payment money goes), so it is never asked twice; any other expense
  /// gets "Delete Lunch?" with what it does to today.
  Future<bool?> _checkPaymentsBeforeDelete(
    ExpenseBloc expenseBloc,
    ExpenseEntity expense, {
    Offset? origin,
  }) async {
    final PurchaseChangeImpact? impact;
    try {
      impact = await expenseBloc.tabPurchases.impactOf(
        expense.id,
        deleting: true,
      );
    } catch (e) {
      debugPrint('[error] Checking payments before deleting an expense: $e');
      if (mounted) {
        AppSnack.show(context, PurchaseImpactDialog.deleteCheckFailed);
      }
      return null;
    }
    if (!mounted) return null;
    if (impact == null || !impact.touchesPayments) {
      final today = await expenseBloc.todayWithout(expense);
      if (!mounted) return null;
      final history = context.read<ExpenseHistoryBloc>().state;
      final delete = await DeleteExpenseDialog.show(
        context,
        expense: expense,
        name: _titleOf(expense),
        categoryName: _findCategory(
          history.categories,
          expense.categoryId,
        )?.name,
        currency: _currencyOf(expense),
        today: today,
        origin: origin,
      );
      return delete ? true : null;
    }
    final confirmed = await PurchaseImpactDialog.show(
      context,
      impact: impact,
      deleting: true,
    );
    return confirmed ? false : null;
  }

  /// Whether a swiped row (held open while it asks) may leave. The delete
  /// itself happens once the row has folded away (see
  /// [_buildDismissibleRow]); deleting here would refresh the list
  /// mid-animation and make the rows below jump.
  Future<bool> _confirmSwipe(ExpenseEntity expense, Offset? origin) async {
    final expenseBloc = context.read<ExpenseBloc?>();
    if (expenseBloc == null) return false;
    final undoable = await _askBeforeDelete(
      expenseBloc,
      expense,
      origin: origin,
    );
    if (undoable == null || !mounted) return false;
    AppHaptics.confirm();
    if (!undoable) _confirmedDeletes.add(expense.id);
    return true;
  }

  /// Delete from the long-press actions or a screen reader's Delete
  /// action: the same question as a swipe; the row then leaves at once.
  Future<void> _deleteAsked(ExpenseEntity expense, Offset? origin) async {
    final expenseBloc = context.read<ExpenseBloc?>();
    if (expenseBloc == null) return;
    final undoable = await _askBeforeDelete(
      expenseBloc,
      expense,
      origin: origin,
    );
    if (undoable == null || !mounted) return;
    AppHaptics.confirm();
    _deleteWithUndo(expense, undoable: undoable);
  }

  /// The centre of the row [rowContext] draws, where the question grows
  /// from; null once the row is gone.
  static Offset? _centreOf(BuildContext rowContext) {
    if (!rowContext.mounted) return null;
    final box = rowContext.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  /// What a notice or the question calls [expense]: its note, else its
  /// category's name.
  String _titleOf(ExpenseEntity expense) {
    final note = expense.note?.trim() ?? '';
    if (note.isNotEmpty) return note;
    final categories = context.read<ExpenseHistoryBloc>().state.categories;
    return _findCategory(categories, expense.categoryId)?.name ?? '';
  }

  /// The currency of [expense]'s budget.
  String? _currencyOf(ExpenseEntity expense) {
    final history = context.read<ExpenseHistoryBloc>().state;
    return history.budgetMap[expense.budgetId]?.currency ??
        history.budgetCurrency;
  }

  Future<void> _showRowActions(
    ExpenseEntity expense,
    ExpenseCategory? category,
    BudgetEntity? budget, {
    Offset? Function()? origin,
  }) async {
    AppHaptics.selection();
    // Whether there is anywhere to move it, and the bill a payment paid.
    // Either may be unreadable; the sheet still opens.
    final (budgets, billTitle) = await (
      MoveExpenseSheet.loadBudgets(),
      PaidBill.titleOf(expense),
    ).wait;
    if (!mounted) return;
    final action = await ExpenseActionsSheet.show(
      context,
      expense: expense,
      category: category,
      currency:
          budget?.currency ??
          context.read<ExpenseHistoryBloc>().state.budgetCurrency,
      canMove: budgets == null || MoveExpenseSheet.hasTarget(budgets, expense),
      billTitle: billTitle,
    );
    if (action == null || !mounted) return;
    switch (action) {
      case ExpenseRowAction.edit:
        context.pushUnique('/app/expenses/edit/${expense.id}');
      case ExpenseRowAction.duplicate:
        context.pushUnique('/app/expenses/add?copy=${expense.id}');
      case ExpenseRowAction.move:
        final expenseBloc = context.read<ExpenseBloc?>();
        final target = await MoveExpenseSheet.show(
          context,
          expense: expense,
          budgets: budgets,
          billTitle: billTitle,
        );
        if (target == null || !mounted || expenseBloc == null) return;
        _moving = (name: target.name, original: expense);
        expenseBloc.add(
          ExpenseUpdate(
            expense.copyWith(budgetId: target.id, updatedAt: DateTime.now()),
            movedFrom: expense.budgetId,
          ),
        );
      case ExpenseRowAction.delete:
        await _deleteAsked(expense, origin?.call());
    }
  }

  /// Enters combined mode: makes sure budgets are loaded, lets the user pick
  /// which budgets to view together, then applies the selection.
  Future<void> _chooseCombinedBudgets() async {
    final bloc = context.read<ExpenseHistoryBloc>();
    final wasCombined = bloc.state.isCombinedMode;

    if (!wasCombined) {
      // Entering the combined view re-reads the budgets; wait for them.
      bloc.add(const ExpenseHistoryToggleViewMode());
      var load = BudgetsLoad.failed;
      try {
        final read = await bloc.stream
            .firstWhere(
              (s) =>
                  s.budgetsLoad == BudgetsLoad.loaded ||
                  s.budgetsLoad == BudgetsLoad.failed,
            )
            .timeout(const Duration(seconds: 5));
        load = read.budgetsLoad;
      } on TimeoutException catch (e) {
        debugPrint('[error] Loading budgets to view together: $e');
      }
      if (!mounted) return;
      if (load == BudgetsLoad.failed || bloc.state.allBudgets.isEmpty) {
        bloc.add(const ExpenseHistoryExitCombinedView());
        AppSnack.show(
          context,
          load == BudgetsLoad.failed
              ? "Couldn't load your budgets. Try again."
              : 'You need at least one budget to combine.',
        );
        return;
      }
    }
    if (!mounted) return;

    final selected = await BudgetSelectionSheet.show(
      context: context,
      allBudgets: bloc.state.allBudgets,
      initiallySelected: bloc.state.selectedBudgetIds,
    );
    if (!mounted) return;

    if (selected == null) {
      // Cancelled without a usable selection: fall back to the active budget.
      if (bloc.state.selectedBudgetIds.isEmpty) {
        bloc.add(const ExpenseHistoryExitCombinedView());
      }
      return;
    }
    bloc.add(ExpenseHistorySetBudgetSelection(selected));
    bloc.add(const ExpenseHistoryApplyCombinedView());
  }

  void _exitCombined() {
    _searchController.clear();
    context.read<ExpenseHistoryBloc>().add(
      const ExpenseHistoryExitCombinedView(),
    );
  }

  Future<void> _refresh() async {
    final bloc = context.read<ExpenseHistoryBloc>();
    bloc.add(const ExpenseHistoryRefresh());
    await bloc.stream
        .firstWhere((s) => s.status != ExpenseHistoryStatus.refreshing)
        .timeout(const Duration(seconds: 8), onTimeout: () => bloc.state);
  }

  @override
  Widget build(BuildContext context) {
    // ExpenseBloc drives create/update/delete. It is provided by the route;
    // fall back gracefully when absent (e.g. isolated widget tests).
    final expenseBloc = context.read<ExpenseBloc?>();

    Widget body = SafeArea(
      bottom: false,
      child: BlocConsumer<ExpenseHistoryBloc, ExpenseHistoryState>(
        // The query lands in state on every keystroke but the list only
        // changes when the debounce fires, so rebuilding the rows on each
        // character was pure waste. The search field is driven by its own
        // controller.
        buildWhen: (prev, curr) =>
            prev.status != curr.status ||
            !identical(prev.visibleExpenses, curr.visibleExpenses) ||
            !identical(prev.loadedExpenses, curr.loadedExpenses) ||
            !identical(prev.categories, curr.categories) ||
            prev.summary != curr.summary ||
            prev.summaryByCurrency != curr.summaryByCurrency ||
            prev.filter != curr.filter ||
            prev.viewMode != curr.viewMode ||
            prev.selectedBudgetIds != curr.selectedBudgetIds ||
            prev.budgetMap != curr.budgetMap ||
            prev.budgetName != curr.budgetName ||
            prev.budgetCurrency != curr.budgetCurrency ||
            prev.extras != curr.extras ||
            // The day line's markers and results.
            prev.dayTargets != curr.dayTargets ||
            // Tab payments and budget markers hide while searching.
            prev.query.isEmpty != curr.query.isEmpty ||
            prev.errorMessage != curr.errorMessage,
        listenWhen: (prev, curr) =>
            curr.status == ExpenseHistoryStatus.error &&
            prev.status != ExpenseHistoryStatus.error,
        listener: (context, state) {
          // The full error view handles the empty case; otherwise surface
          // the failure without hiding the data on screen.
          if (state.allExpenses.isNotEmpty) {
            AppSnack.show(
              context,
              state.errorMessage == null ||
                      state.errorMessage == ExpenseHistoryBloc.loadFailedMessage
                  ? "Couldn't refresh expenses. Try again in a moment."
                  : state.errorMessage!,
            );
          }
        },
        builder: (context, state) => _buildPanes(context, state),
      ),
    );

    if (expenseBloc != null) {
      body = BlocListener<ExpenseBloc, ExpenseState>(
        bloc: expenseBloc,
        listenWhen: (prev, curr) =>
            prev.status != curr.status &&
            (curr.status == ExpenseBlocStatus.success ||
                curr.status == ExpenseBlocStatus.error) &&
            curr.message != null,
        listener: (context, state) {
          final moving = _moving;
          _moving = null;
          final titleOf = _titleOf;
          final currencyOf = _currencyOf;
          if (moving != null &&
              state.status == ExpenseBlocStatus.success &&
              state.lastAction == ExpenseAction.updated) {
            final original = moving.original;
            ExpenseUndo.offerMoved(
              ScaffoldMessenger.of(context),
              original,
              title: titleOf(original),
              currency: currencyOf(original),
              to: moving.name,
              after: state.afterAdd,
            );
            expenseBloc.add(const ExpenseClearMessage());
            return;
          }
          // A swiped row leaves the list before its delete runs; when the
          // delete fails, read the list again so the row comes back.
          if (state.status == ExpenseBlocStatus.error) {
            _comingBack.clear();
            context.read<ExpenseHistoryBloc>().add(
              const ExpenseHistoryRefresh(),
            );
          }
          final deleted = state.lastAction == ExpenseAction.deleted
              ? state.lastDeleted
              : null;
          final link = state.lastDeletedLink;
          final messenger = ScaffoldMessenger.of(context);
          if (deleted != null) {
            // "Lunch ₹120 deleted · Undo", like the notice after an add; a
            // delete made while it is up joins it.
            ExpenseUndo.offer(
              messenger,
              deleted,
              title: titleOf(deleted),
              currency: currencyOf(deleted),
              onUndo: () {
                _comingBack[deleted.id] = deleted;
                expenseBloc.add(ExpenseRestore(deleted, link: link));
              },
            );
          } else if (state.status == ExpenseBlocStatus.success &&
              state.lastAction == ExpenseAction.restored) {
            // The row coming back in place is the answer (it tints); Undo
            // has said what came back to a screen reader.
            _settleBack(messenger);
          } else if (state.status == ExpenseBlocStatus.error &&
              ExpenseUndo.showInLiveBatch(messenger, state.message!)) {
            // Shown at once in the delete notice, which keeps its Undo.
          } else {
            AppSnack.present(messenger, AppSnack.bar(_quietMessage(state)));
          }
          expenseBloc.add(const ExpenseClearMessage());
        },
        child: body,
      );
    }

    // A budget's own page: its name, Back, Search and Sort and filter in
    // an app bar over the list.
    if (widget.budgetId != null) {
      return Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: BlocBuilder<ExpenseHistoryBloc, ExpenseHistoryState>(
            buildWhen: (prev, curr) =>
                prev.budgetName != curr.budgetName ||
                prev.filter != curr.filter,
            builder: (context, state) => AppBar(
              title: Text(state.budgetName ?? 'Budget'),
              actions: [_searchButton(), _sortFilterButton(state)],
            ),
          ),
        ),
        body: body,
      );
    }

    // Adding is the bar's + (AppShell).
    return Scaffold(body: body);
  }

  Widget _searchButton() => IconButton(
    key: const Key('searchButton'),
    icon: const Icon(Icons.search_rounded),
    tooltip: ActivityCopy.search,
    onPressed: _openSearch,
  );

  Widget _sortFilterButton(ExpenseHistoryState state) {
    final theme = Theme.of(context);
    final on = SortFilterSheet.countOn(state.filter);
    return IconButton(
      key: const Key('sortFilterButton'),
      tooltip: on == 0
          ? ActivityCopy.sortAndFilter
          : '${ActivityCopy.sortAndFilter}, $on on',
      onPressed: _openSortFilter,
      icon: Badge(
        isLabelVisible: on > 0,
        label: Text('$on'),
        backgroundColor: theme.colorScheme.onSurface,
        textColor: theme.scaffoldBackgroundColor,
        child: const Icon(Icons.tune_rounded),
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────

  /// Spending's header: the title, the budget menu under it, Convert,
  /// Search, Sort and filter, and Share.
  Widget _buildHeader(ExpenseHistoryState state) {
    final theme = Theme.of(context);
    if (widget.budgetId != null) return _pinnedLead(state);
    final caption = state.isCombinedMode
        ? 'Each expense keeps its own budget'
        : null;
    final lead = _lead(state);
    final header = ActivityHeader(
      start: 20,
      // App bar h1: 22/700 (spec §1.3).
      titleStyle: theme.textTheme.titleLarge?.copyWith(
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.33,
        color: theme.colorScheme.onSurface,
      ),
      // The budgets shown are named only when several are viewed together;
      // one budget is named by the lead line.
      below: [
        if (state.isCombinedMode)
          _BudgetMenu(
            state: state,
            onSwitchBudget: () => ActiveBudgetSelector.open(context),
            onCombine: _chooseCombinedBudgets,
            onSingle: _exitCombined,
            onInfo: () => InfoIcon.showSheet(context, _expenseListInfo(state)),
          ),
        if (caption != null)
          Text(
            caption,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        // The share's status line (R-11): said while the file is made.
        if (_exporting != null)
          ReportExportStatus(
            key: const ValueKey('spendingExportStatus'),
            kind: _exporting!,
          ),
      ],
      actions: [
        // Spec §3.3 item 1: one row of plain icons, "Convert a price" (the
        // converter's quick sheet, before paying), "Search expenses" and
        // "Sort and filter"; the budget menu is the lead's budget name.
        IconButton(
          key: const Key('convertPill'),
          icon: const Icon(Icons.currency_exchange_rounded),
          tooltip: ConvertSheet.title,
          onPressed: () => ConvertSheet.show(context),
        ),
        _searchButton(),
        _sortFilterButton(state),
        // Share the period's report as CSV or PDF; it needs the report.
        if (context.read<ReportsBloc?>() != null)
          ReportExportAction(
            onExporting: (kind) => setState(() => _exporting = kind),
          ),
      ],
    );
    // The lead runs the full width under the title row.
    if (lead == null) return header;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [header, lead],
    );
  }

  /// The budget menu, from the lead's budget name: switch budget, view
  /// budgets together, and what this list is.
  Future<void> _openBudgetMenu() {
    final state = context.read<ExpenseHistoryBloc>().state;
    return TitledSheet.show(
      context,
      title: state.budgetName ?? 'Budget shown',
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetAction(
            key: const Key('viewModeToggle'),
            icon: Icons.swap_horiz_rounded,
            label: 'Switch budget',
            onPressed: () {
              Navigator.of(sheetContext).pop();
              ActiveBudgetSelector.open(context);
            },
          ),
          SheetAction(
            key: const Key('combineBudgets'),
            icon: Icons.layers_outlined,
            label: 'View budgets together',
            onPressed: () {
              Navigator.of(sheetContext).pop();
              _chooseCombinedBudgets();
            },
          ),
          if (_spending)
            SheetAction(
              key: const Key('spendingFullReport'),
              icon: Icons.history_rounded,
              label: 'Earlier periods and other dates',
              onPressed: () {
                Navigator.of(sheetContext).pop();
                context.pushUnique(AppRouter.reportPath);
              },
            ),
          SheetAction(
            key: const Key('aboutThisList'),
            icon: Icons.info_outline_rounded,
            label: 'About this list',
            onPressed: () {
              Navigator.of(sheetContext).pop();
              InfoIcon.showSheet(context, _expenseListInfo(state));
            },
          ),
        ],
      ),
    );
  }

  /// Totals of every expense in scope (the budget's Period Spending, and
  /// each category's share for ranking the shortcuts), kept while the list
  /// identity holds.
  List<ExpenseEntity>? _totalsSource;
  double _periodTotal = 0;
  Map<String, double> _spentByCategory = const {};
  Map<String, int> _countByCategory = const {};

  void _totalsFor(ExpenseHistoryState state) {
    if (identical(_totalsSource, state.allExpenses)) return;
    _totalsSource = state.allExpenses;
    _periodTotal = const CalculateExpenseSummaryUseCase()(
      state.allExpenses,
    ).totalAmount;
    final byCategory = <String, double>{};
    final counts = <String, int>{};
    for (final e in state.allExpenses) {
      byCategory[e.categoryId] = (byCategory[e.categoryId] ?? 0) + e.amount;
      counts[e.categoryId] = (counts[e.categoryId] ?? 0) + 1;
    }
    _spentByCategory = byCategory;
    _countByCategory = counts;
  }

  /// The engine's today: the last day of the active budget's targets.
  static DateTime? _today(ExpenseHistoryState state) {
    if (state.isCombinedMode || state.dayTargets.isEmpty) return null;
    return state.dayTargets.keys.reduce((a, b) => a.isAfter(b) ? a : b);
  }

  /// Spec §3.3 item 2: "December ⌄" as a 48 dp button to the budget menu,
  /// then "₹6,000 spent in 9 days" (the budget's Period Spending over the
  /// days of its period so far) as its own sentence: beside the button when
  /// they fit, under it when not (large text), so no line starts with
  /// punctuation. Null in a combined view, whose summary says it instead.
  Widget? _lead(ExpenseHistoryState state) {
    final name = state.budgetName;
    if (state.isCombinedMode || name == null) return null;
    _totalsFor(state);
    final theme = Theme.of(context);
    final line = context.line;
    final parts = ActivityCopy.lead(
      AppMoney.format(_periodTotal, currency: state.budgetCurrency),
      state.dayTargets.isEmpty ? null : state.dayTargets.length,
    );
    final base = TextStyle(
      fontSize: 15,
      height: 1.45,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final ink = theme.colorScheme.onSurface;
    final shape = RoundedRectangleBorder(
      borderRadius: AppSpacing.borderRadiusSm,
    );
    // Drawn like Home's budget switcher: the name bold with a chevron, the
    // target the full 48 dp and the word's width plus 8 dp each side.
    final button = Transform.translate(
      offset: Offset(
        Directionality.of(context) == TextDirection.rtl ? 8 : -8,
        0,
      ),
      child: Semantics(
        button: true,
        label: 'Budget shown: $name. Change budget',
        excludeSemantics: true,
        onTap: _openBudgetMenu,
        child: Material(
          type: MaterialType.transparency,
          shape: shape,
          child: InkWell(
            key: const Key('activityBudgetLink'),
            onTap: _openBudgetMenu,
            customBorder: shape,
            splashFactory: NoSplash.splashFactory,
            highlightColor: line.raised,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: base.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.expand_more_rounded,
                      size: AppSizes.inlineIcon(context, AppSizes.iconLg),
                      color: ink,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final sentence = Padding(
      // Under the button (large text) it starts where the name starts.
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.xxs),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: parts.amount,
              style: AppTypography.figureAt(
                context.appTypography.moneyBody,
                size: 15,
                weight: FontWeight.w700,
              ).copyWith(color: ink),
            ),
            TextSpan(text: parts.after),
          ],
        ),
        style: base,
      ),
    );
    return Padding(
      key: const Key('activityLead'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, AppSpacing.xxs),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [button, sentence],
      ),
    );
  }

  /// A budget's own page under its app bar: "₹1,240 spent in 9 days" and,
  /// when another budget is active, a plain line saying Today follows that
  /// one, so nobody thinks the dock's Spending has changed.
  Widget _pinnedLead(ExpenseHistoryState state) {
    _totalsFor(state);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final ink = theme.colorScheme.onSurface;
    final parts = ActivityCopy.lead(
      AppMoney.format(_periodTotal, currency: state.budgetCurrency),
      state.dayTargets.isEmpty ? null : state.dayTargets.length,
    );
    final active = state.activeBudgetName;
    return Padding(
      key: const Key('activityLead'),
      padding: const EdgeInsets.fromLTRB(20, AppSpacing.xs, 20, AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: parts.amount,
                  style: AppTypography.figureAt(
                    context.appTypography.moneyBody,
                    size: 15,
                    weight: FontWeight.w700,
                  ).copyWith(color: ink),
                ),
                TextSpan(text: parts.after),
              ],
            ),
            style: TextStyle(fontSize: 15, height: 1.45, color: muted),
          ),
          if (active != null)
            Text(
              ActivityCopy.notActiveBudget(active),
              key: const Key('activityNotActive'),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
        ],
      ),
    );
  }

  // ── Scroll view ──────────────────────────────────────────────────────────

  /// The list alone, the list beside the picked expense's details, or
  /// (in a single pane beside the rail) a tapped expense's details.
  Widget _buildPanes(BuildContext context, ExpenseHistoryState state) {
    final window = AppWindow.widthOf(context);
    final twoPanes = AppWindow.listAndDetails(context);
    // Details alone make sense only in a single pane beside the rail.
    final alone = window != WindowWidth.compact && !twoPanes;
    if (!alone && _detailsEntry != null) {
      // The list is on screen again (turned, or text made smaller).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _closeDetailsAlone();
      });
    }

    if (alone && _detailsEntry != null && _pickedId != null) {
      _shownPickId = null;
      return Stack(
        children: [
          // Kept, out of sight, so the list comes back where it was.
          Offstage(child: TickerMode(enabled: false, child: _list(state))),
          _detailsPane(_pickedId!, onBack: _closeDetailsAlone),
        ],
      );
    }
    if (!twoPanes) {
      _shownPickId = null;
      return _list(state);
    }

    final shown = _shownInOrder(state);
    if (_goneId != null && !shown.any((e) => e.id == _goneId)) _goneId = null;
    String? pick;
    for (final e in shown) {
      if (e.id == _goneId) continue;
      pick ??= e.id;
      if (e.id == _pickedId) {
        pick = e.id;
        break;
      }
    }
    _shownPickId = pick;
    final width = MediaQuery.sizeOf(context).width;
    const listWidth = AppWindow.listPaneWidth;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: listWidth,
          child: AppPaneMedia(
            width: listWidth,
            atEnd: false,
            child: _list(state),
          ),
        ),
        ColoredBox(color: context.line.hair, child: const SizedBox(width: 1)),
        Expanded(
          child: AppPaneMedia(
            width: width - listWidth - 1,
            atStart: false,
            // Nothing listed: the list says so, the pane stays empty.
            child: pick == null ? const SizedBox.expand() : _detailsPane(pick),
          ),
        ),
      ],
    );
  }

  Widget _list(ExpenseHistoryState state) =>
      KeyedSubtree(key: _listKey, child: _buildScroll(context, state));

  /// The details of [id] in a pane, with their own bloc; Back when they
  /// replace the list.
  Widget _detailsPane(String id, {VoidCallback? onBack}) {
    return BlocProvider<ExpenseBloc>(
      key: ValueKey(onBack == null ? 'detailsBeside' : 'detailsAlone'),
      create: (_) => (widget.createDetailsBloc ?? getIt.call<ExpenseBloc>)(),
      child: ExpenseDetailsScreen(
        expenseId: id,
        pane: ExpenseDetailsPane(
          onBack: onBack,
          onClosed: () => _onDetailsClosed(id),
        ),
      ),
    );
  }

  Widget _buildScroll(BuildContext context, ExpenseHistoryState state) {
    _totalsFor(state);
    // Shown with a query kept from before, Back still closes the search.
    if ((_searching || state.query.isNotEmpty) && _searchEntry == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _holdSearchOnBack());
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      // Each sliver keeps its own padding; the body only adds the gutters
      // that centre it on a tablet (the shell's bar clears the bottom).
      child: AppPageBody(
        padding: EdgeInsets.zero,
        builder: (context, padding) => CustomScrollView(
          key: const ValueKey('loaded'),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            for (final sliver in <Widget>[
              // Search replaces the title row: Back and an underline field.
              if (_searching || state.query.isNotEmpty)
                SliverToBoxAdapter(
                  child: ExpenseSearchBar(
                    key: const Key('activitySearch'),
                    autofocus: _searching && state.query.isEmpty,
                    controller: _searchController,
                    onChanged: (query) => context
                        .read<ExpenseHistoryBloc>()
                        .add(ExpenseHistorySearchChanged(query)),
                    onClear: () => context.read<ExpenseHistoryBloc>().add(
                      const ExpenseHistorySearchChanged(''),
                    ),
                    onBack: _closeSearch,
                  ),
                )
              else
                SliverToBoxAdapter(child: _buildHeader(state)),
              if (_spending) ...[
                if (state.allExpenses.isNotEmpty)
                  SliverToBoxAdapter(child: SpendingTabs(controller: _tabs)),
                // Only the part under the tabs changes with the view.
                SliverFadeTransition(
                  opacity: _viewFade,
                  sliver: SliverMainAxisGroup(
                    slivers: _view == SpendingView.byCategory
                        ? _buildByCategory(context, state)
                        : _buildByDay(context, state),
                  ),
                ),
              ] else ...[
                // A budget's own page: its category shortcuts, then the list.
                if (state.allExpenses.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: QuickFilterChips(
                      current: state.filter,
                      categories: state.categories,
                      spentByCategory: _spentByCategory,
                      onSelected: (filter) => context
                          .read<ExpenseHistoryBloc>()
                          .add(ExpenseHistoryFilterChanged(filter)),
                    ),
                  ),
                  SliverToBoxAdapter(child: _buildStatus(state)),
                ],
                ..._buildResults(context, state),
              ],
            ])
              SliverPadding(
                padding: EdgeInsets.only(
                  left: padding.left,
                  right: padding.right,
                ),
                sliver: sliver,
              ),
          ],
        ),
      ),
    );
  }

  /// By day: "Day by day" folded above the list (a running budget's days
  /// against their Safe Spending), the status line, then the days.
  List<Widget> _buildByDay(BuildContext context, ExpenseHistoryState state) {
    final today = _today(state);
    final days = state.dayTargets.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final currency = state.budgetCurrency ?? '';
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return [
      if (state.allExpenses.isNotEmpty && days.isNotEmpty)
        SliverToBoxAdapter(
          child: DayByDayFold(
            open: _foldOpen,
            onChanged: (open) => setState(() => _foldOpen = open),
            summary: DayByDayFold.overDays(days, today),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  ReportCopy.dayByDayIntro,
                  style: LineType.meta.copyWith(color: muted),
                ),
                const SizedBox(height: AppSpacing.sm),
                DayByDay(
                  days: days,
                  today: today,
                  currency: currency,
                  onOpenDay: (day) =>
                      _openDay(state, day, days, currency, today),
                ),
              ],
            ),
          ),
        ),
      if (state.allExpenses.isNotEmpty)
        SliverToBoxAdapter(child: _buildStatus(state)),
      ..._buildResults(context, state),
    ];
  }

  /// A day of the chart: its expenses in a sheet, then the one picked.
  Future<void> _openDay(
    ExpenseHistoryState state,
    DateTime day,
    List<DayTarget> days,
    String currency,
    DateTime? today,
  ) async {
    DayFigures? figures;
    for (final d in days) {
      if (calendarDaysBetween(d.date, day) == 0) {
        figures = DayFigures.of(
          d,
          currency: currency,
          isToday: today != null && calendarDaysBetween(d.date, today) == 0,
        );
      }
    }
    final chosen = await ReportDaySheet.show(
      context,
      day: day,
      figures: figures,
      expenses: state.allExpenses,
      categories: state.categories,
      currency: currency,
    );
    if (chosen != null && mounted) _openExpense(chosen.id);
  }

  /// Every category with expenses in scope, largest first: its total,
  /// how many and its share of the whole.
  List<CategoryAnalytics> _ranked(ExpenseHistoryState state) {
    _totalsFor(state);
    final total = _spentByCategory.values.fold(0.0, (a, b) => a + b);
    return [
      for (final MapEntry(key: id, value: amount) in _spentByCategory.entries)
        CategoryAnalytics(
          categoryId: id,
          categoryName:
              _findCategory(state.categories, id)?.name ?? 'Uncategorised',
          colorHex: '',
          totalAmount: amount,
          transactionCount: _countByCategory[id] ?? 0,
          percentageOfTotal: total <= 0 ? 0 : amount / total * 100,
        ),
    ]..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
  }

  /// By category: where the money went, ranked, each category with its
  /// expenses under it. Each category's figures are its whole period;
  /// search narrows the expenses listed, and a category none of whose
  /// expenses match is left out. The change against the stretch before
  /// comes from the report, for one budget.
  List<Widget> _buildByCategory(
    BuildContext context,
    ExpenseHistoryState state,
  ) {
    if (state.allExpenses.isEmpty || state.visibleExpenses.isEmpty) {
      return [
        if (state.allExpenses.isNotEmpty)
          SliverToBoxAdapter(child: _buildStatus(state)),
        ..._buildResults(context, state),
      ];
    }
    final currency = state.displayCurrency;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    if (currency == null) {
      // Budgets in different currencies can't share one total.
      return [
        SliverToBoxAdapter(child: _buildStatus(state)),
        SliverToBoxAdapter(
          child: Padding(
            key: const Key('spendingCategoriesMixed'),
            padding: const EdgeInsets.fromLTRB(20, AppSpacing.sm, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'These budgets are in different currencies, so their '
                  'categories can’t be added up together.',
                  style: LineType.meta.copyWith(color: muted),
                ),
                TextButton(
                  onPressed: _exitCombined,
                  child: const Text('View one budget'),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    final ranked = _ranked(state);
    final reports = context.read<ReportsBloc?>();
    Widget groups(ReportChangeFigures? change) => SliverMainAxisGroup(
      slivers: _categoryGroups(state, ranked, currency, change),
    );
    return [
      SliverToBoxAdapter(child: _buildStatus(state)),
      if (reports == null || state.isCombinedMode)
        groups(null)
      else
        BlocBuilder<ReportsBloc, ReportsState>(
          bloc: reports,
          buildWhen: (a, b) =>
              !identical(a.data, b.data) ||
              a.followsBudget != b.followsBudget ||
              a.followedBudgetId != b.followedBudgetId,
          builder: (context, r) => groups(
            r.followsBudget && r.followedBudgetId == null && r.data != null
                ? ReportChangeFigures.of(r.data!)
                : null,
          ),
        ),
    ];
  }

  List<Widget> _categoryGroups(
    ExpenseHistoryState state,
    List<CategoryAnalytics> ranked,
    String currency,
    ReportChangeFigures? change,
  ) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final shown = <String, List<ExpenseEntity>>{};
    for (final e in state.visibleExpenses) {
      (shown[e.categoryId] ??= []).add(e);
    }
    final entries = <Object>[];
    for (var i = 0; i < ranked.length; i++) {
      final own = shown[ranked[i].categoryId];
      if (own == null || own.isEmpty) continue;
      own.sort((a, b) => b.time.compareTo(a.time));
      entries
        ..add(_RankEntry(i + 1, ranked[i]))
        ..addAll(own);
    }
    final largest = ranked.isEmpty ? 0.0 : ranked.first.totalAmount;
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, AppSpacing.xs, 20, 0),
          child: Text(
            ReportCopy.whereSub(change?.previous),
            style: LineType.meta.copyWith(color: muted),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, AppSpacing.xs, 20, 0),
        sliver: SliverList.builder(
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final entry = entries[i];
            if (entry is _RankEntry) {
              final a = entry.analytics;
              return Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.sm),
                child: CategoryRankRow(
                  key: ValueKey('spendingCategory_${a.categoryId}'),
                  rank: entry.rank,
                  divided: i > 0,
                  analytics: a,
                  category: _findCategory(state.categories, a.categoryId),
                  fraction: largest <= 0 ? 0 : a.totalAmount / largest,
                  currency: currency,
                  change: change?.byCategory[a.categoryId],
                  previous: change?.previous,
                  hint: 'Shows them by day',
                  onTap: () =>
                      _showView(SpendingView.byDay, category: a.categoryId),
                ),
              );
            }
            final e = entry as ExpenseEntity;
            return ExpenseHistoryItem(
              key: ValueKey('spendingCategoryExpense_${e.id}'),
              expense: e,
              category: _findCategory(state.categories, e.categoryId),
              // Ranked across days: each row says its day.
              when: AppDates.weekday(e.date),
              currency: _currencyOf(e) ?? currency,
              tabName: state.extras.tabNameByExpense[e.id],
              matchedTag: state.searchTagOf(e),
              onTap: () => _openExpense(e.id),
              selected: _shownPickId == null ? null : e.id == _shownPickId,
            );
          },
        ),
      ),
    ];
  }

  /// The status line: what is shown and in what order, Clear filters,
  /// and the sheet's filters as removable chips (spec §3.3, A-02, A-09).
  Widget _buildStatus(ExpenseHistoryState state) {
    final bloc = context.read<ExpenseHistoryBloc>();
    final filter = state.filter;
    final currency = state.mixesCurrencies ? null : state.displayCurrency;
    final shown = state.visibleExpenses.length;
    final narrowed = filter.isActive || state.query.isNotEmpty;
    final searchAmount = state.searchAmount;
    final count = ActivityCopy.countLine(
      shown: shown,
      total: state.allExpenses.length,
      narrowed: narrowed,
      query: state.query,
      amount: currency == null
          ? null
          : AppMoney.format(state.summary.totalAmount, currency: currency),
      tags: state.searchTags,
      amountOf: searchAmount == null
          ? null
          : currency == null
          ? state.query.trim()
          : AppMoney.format(searchAmount, currency: currency),
    );
    void set(ExpenseHistoryFilter f) =>
        bloc.add(ExpenseHistoryFilterChanged(f));
    final money = _filterCurrency(state);
    final category = filter.categoryId;
    final chips = <SheetFilterChip>[
      // Spending has no category shortcuts: a category's row in By
      // category sets it, and its chip clears it.
      if (_spending && category != null)
        (
          key: 'category',
          label: ActiveFilterChips.categoryName(category, state.categories),
          onRemove: () => set(filter.copyWithCategory(null)),
        ),
      if (filter.kind != ExpenseKind.all)
        (
          key: 'kind',
          label: filter.kind.label,
          onRemove: () => set(filter.copyWithKind(ExpenseKind.all)),
        ),
      if (filter.dateFrom != null || filter.dateTo != null)
        (
          key: 'dates',
          label: _datesLabel(filter),
          onRemove: () => set(filter.copyWithDateRange(from: null, to: null)),
        ),
      if (filter.minAmount != null || filter.maxAmount != null)
        (
          key: 'amount',
          label: _amountLabel(filter, money),
          onRemove: () =>
              set(filter.copyWithMinAmount(null).copyWithMaxAmount(null)),
        ),
      for (final tag in filter.tags)
        (
          key: 'tag_$tag',
          label: ExpenseTag.label(tag),
          onRemove: () => set(filter.copyWithoutTag(tag)),
        ),
      if (filter.receiptOnly)
        (
          key: 'receipt',
          label: 'With a receipt',
          onRemove: () => set(filter.copyWithReceiptOnly(false)),
        ),
    ];
    return ActivityStatus(
      count: count,
      sort: ActivityCopy.sortLine(state.sort),
      sheetFilters: chips,
      // Clear filters keeps the search.
      onClear: filter.isActive && shown > 0
          ? () => set(const ExpenseHistoryFilter())
          : null,
    );
  }

  /// "Today", "This week", or the days ("7 – 9 Dec").
  static String _datesLabel(ExpenseHistoryFilter f) {
    final preset = QuickDatePreset.of(f);
    if (preset != null) return preset.label;
    final from = f.dateFrom;
    final to = f.dateTo;
    if (from != null && to != null) {
      return from.dateOnly == to.dateOnly
          ? AppDates.dayMonth(from)
          : AppDates.span(from, to);
    }
    if (from != null) return 'Since ${AppDates.dayMonth(from)}';
    return 'Up to ${AppDates.dayMonth(to!)}';
  }

  /// "₹500 or more", "Up to ₹500", or "₹100 – ₹500".
  static String _amountLabel(ExpenseHistoryFilter f, String? currency) {
    final min = f.minAmount;
    final max = f.maxAmount;
    String a(double v) => ActiveFilterChips.amountLabel(v, currency);
    if (min != null && max != null) return '${a(min)} – ${a(max)}';
    if (min != null) return '${a(min)} or more';
    return 'Up to ${a(max!)}';
  }

  /// The controls above stay put; only this part switches between
  /// skeleton, error, empty and the list, so a load never makes the
  /// controls disappear and reappear.
  List<Widget> _buildResults(BuildContext context, ExpenseHistoryState state) {
    final Widget? child;
    final neverLoaded =
        state.status == ExpenseHistoryStatus.initial ||
        (state.status == ExpenseHistoryStatus.loading &&
            state.allExpenses.isEmpty);
    if (neverLoaded) {
      // Local data usually arrives first; the skeleton only shows when it
      // does not.
      child = const ExpenseListSkeleton(key: ValueKey('loading'));
    } else if (state.status == ExpenseHistoryStatus.error &&
        state.allExpenses.isEmpty) {
      child = ExpenseHistoryErrorWidget(
        key: const ValueKey('error'),
        message: state.errorMessage ?? "Couldn't load expenses",
        onRetry: () => context.read<ExpenseHistoryBloc>().add(
          const ExpenseHistoryRefresh(),
        ),
      );
    } else if (state.isEmpty && _shownExtras(state).isEmpty) {
      final active = ActiveFilterChips.entries(
        state.filter,
        categories: state.categories,
        currency: _filterCurrency(state),
      );
      final filter = state.filter;
      final currency = _filterCurrency(state);
      final category = filter.categoryId;
      // A search the filters hide says what matched nothing, and how many
      // match without the filters; its Clear filters keeps the search.
      final searchWithFilters = state.query.isNotEmpty && filter.isActive;
      child = ExpenseHistoryEmptyState(
        key: const ValueKey('empty'),
        hasAnyExpenses: state.allExpenses.isNotEmpty,
        hasSearchQuery: state.query.isNotEmpty,
        hasActiveFilters: filter.isActive,
        filterCount: active.length,
        title: searchWithFilters
            ? ActivityCopy.searchFiltersEmptyTitle(state.query, active.length)
            : null,
        message: searchWithFilters
            ? ActivityCopy.searchFiltersEmptyBody(
                query: state.query,
                withoutFilters: context
                    .read<ExpenseHistoryBloc>()
                    .matching(const ExpenseHistoryFilter())
                    .length,
                filters: active.length,
                budgetName: state.isCombinedMode ? null : state.budgetName,
              )
            : ActivityCopy.emptySentence(
                filter: filter,
                categoryName: category == null
                    ? null
                    : ActiveFilterChips.categoryName(
                        category,
                        state.categories,
                      ),
                minAmount: filter.minAmount == null
                    ? null
                    : ActiveFilterChips.amountLabel(
                        filter.minAmount!,
                        currency,
                      ),
                maxAmount: filter.maxAmount == null
                    ? null
                    : ActiveFilterChips.amountLabel(
                        filter.maxAmount!,
                        currency,
                      ),
                query: state.query,
                filters: active.length,
                total: state.allExpenses.length,
                budgetName: state.isCombinedMode ? null : state.budgetName,
                combined: state.isCombinedMode,
              ),
        onAddFirst: () => QuickAddSheet.show(context),
        onClearFilters: () {
          final bloc = context.read<ExpenseHistoryBloc>();
          if (filter.isActive) {
            // Clear filters keeps the search.
            bloc.add(const ExpenseHistoryFilterChanged(ExpenseHistoryFilter()));
            return;
          }
          _searchController.clear();
          bloc.add(const ExpenseHistoryClearFilters());
        },
      );
    } else {
      child = null;
    }
    if (child != null) {
      // Sized to its content when that is taller than the room left under
      // the chips and status, so it scrolls instead of overflowing.
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppStateSwitcher(child: child),
        ),
      ];
    }
    return _buildList(context, state);
  }

  /// The tab payments and budget markers the list shows: with no search
  /// and no filter but the kind, as the kind allows, and while more pages
  /// wait, only those on days already loaded (so none lands above rows
  /// still to come).
  static List<ActivityExtra> _shownExtras(ExpenseHistoryState state) {
    final items = state.extras.items;
    if (items.isEmpty || state.query.isNotEmpty) return const [];
    if (state.filter.copyWithKind(ExpenseKind.all).isActive) return const [];
    final kind = state.filter.kind;
    final loaded = state.loadedExpenses;
    final oldest = state.hasMore && loaded.isNotEmpty
        ? loaded
              .map((e) => e.date.dateOnly)
              .reduce((a, b) => a.isBefore(b) ? a : b)
        : null;
    return [
      for (final x in items)
        if ((kind == ExpenseKind.all ||
                (kind == ExpenseKind.payLater && x is TabPaymentExtra) ||
                (kind == ExpenseKind.budgets && x is BudgetMarkerExtra)) &&
            (oldest == null || !x.at.dateOnly.isBefore(oldest)))
          x,
    ];
  }

  /// The day groups with the extras of each day after its expenses
  /// (payments, then markers), and a group for a day with extras only.
  List<(ExpenseGroup, List<ActivityExtra>)> _sections(
    ExpenseHistoryState state,
  ) {
    final groups = _groupsFor(state);
    final shown = _shownExtras(state);
    if (shown.isEmpty) return [for (final g in groups) (g, const [])];
    final byDay = <DateTime, List<ActivityExtra>>{};
    for (final x in shown) {
      (byDay[x.at.dateOnly] ??= []).add(x);
    }
    for (final list in byDay.values) {
      list.sort((a, b) {
        if (a is TabPaymentExtra && b is TabPaymentExtra) {
          return b.at.compareTo(a.at);
        }
        return a is TabPaymentExtra ? -1 : (b is TabPaymentExtra ? 1 : 0);
      });
    }
    final today = DateTime.now().dateOnly;
    final sections = [
      for (final g in groups)
        (g, byDay.remove(g.date) ?? const <ActivityExtra>[]),
      for (final MapEntry(key: day, value: list) in byDay.entries)
        (
          ExpenseGroup(
            type: day == today
                ? ExpenseGroupType.today
                : day == today.addDays(-1)
                ? ExpenseGroupType.yesterday
                : ExpenseGroupType.earlier,
            date: day,
            expenses: const [],
          ),
          list,
        ),
    ];
    final oldest = state.sort == ExpenseSortOption.oldestFirst;
    sections.sort(
      (a, b) => oldest
          ? a.$1.date!.compareTo(b.$1.date!)
          : b.$1.date!.compareTo(a.$1.date!),
    );
    return sections;
  }

  List<Widget> _buildList(BuildContext context, ExpenseHistoryState state) {
    _trackEntering(state);
    _resetScrollIfCriteriaChanged(state);
    if (ExpenseHistoryBloc.isRankedSort(state.sort)) {
      return _buildRanked(context, state);
    }
    final sections = _sections(state);
    final groups = [for (final (g, _) in sections) g];
    final count = state.summary.totalExpenses;
    final summaryCaption = state.isCombinedMode
        ? 'Across ${state.selectedBudgetIds.length} budgets · '
              '$count ${count == 1 ? 'expense' : 'expenses'}'
        : null;

    final today = _today(state);
    return [
      // No side padding: the day line sits 28 dp from the page's edge and
      // each day pads its own right side (spec §3.3 item 4).
      SliverPadding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        sliver: SliverList.builder(
          key: const ValueKey('list'),
          itemCount: groups.length + 2,
          // Day groups are keyed so a new "Today" group (or a day emptied by
          // a delete) never hands another day's element, and its total, to
          // the wrong date.
          findChildIndexCallback: (key) {
            if (key is! ValueKey<String>) return null;
            final value = key.value;
            if (value == 'summary') return 0;
            if (value == 'loadMore') return groups.length + 1;
            for (var i = 0; i < groups.length; i++) {
              if (_groupKey(groups[i]) == value) return i + 1;
            }
            return null;
          },
          itemBuilder: (context, index) {
            if (index == 0) {
              // Only markers or payments shown (Budgets, Pay later with no
              // purchases): there are no expenses to sum.
              // Blueprint: no summary over the plain stream; it totals a
              // search or a filter's results.
              // A combined view keeps it: its per-currency totals are
              // nowhere else.
              // The status line says the count and total; a combined view
              // that mixes currencies adds its per-currency totals here.
              if (state.visibleExpenses.isEmpty ||
                  !state.isCombinedMode ||
                  !state.mixesCurrencies) {
                return const SizedBox.shrink(key: ValueKey('summary'));
              }
              return Padding(
                key: const ValueKey('summary'),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SummaryCard(
                  summary: state.summary,
                  currency: state.displayCurrency,
                  caption: summaryCaption,
                  byCurrency: state.summaryByCurrency,
                ),
              );
            }
            if (index == groups.length + 1) {
              return LoadingMoreIndicator(
                key: const ValueKey('loadMore'),
                hasMore: state.hasMore,
                isLoading: state.status == ExpenseHistoryStatus.loadingMore,
              );
            }
            final (group, extras) = sections[index - 1];
            return _buildGroup(
              context,
              group,
              extras,
              state,
              today: today,
              isFirst: index == 1,
            );
          },
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: AppSizes.fabClearance)),
    ];
  }

  /// Highest or lowest amount: one list ranked across every day, each row
  /// numbered and saying its day ("Food, Mon 7 Dec"), A-06.
  List<Widget> _buildRanked(BuildContext context, ExpenseHistoryState state) {
    final rows = state.loadedExpenses;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(0, AppSpacing.sm, 20, 0),
        sliver: SliverList.builder(
          key: ValueKey('ranked_${state.sort.name}'),
          itemCount: rows.length + 1,
          itemBuilder: (context, index) {
            if (index == rows.length) {
              return LoadingMoreIndicator(
                key: const ValueKey('loadMore'),
                hasMore: state.hasMore,
                isLoading: state.status == ExpenseHistoryStatus.loadingMore,
              );
            }
            final expense = rows[index];
            return Row(
              key: ValueKey('rank_${expense.id}'),
              children: [
                SizedBox(
                  width: 44,
                  child: ExcludeSemantics(
                    child: Text(
                      '${index + 1}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: muted,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: index == 0
                          ? null
                          : Border(top: BorderSide(color: line.hair)),
                    ),
                    child: _buildExpenseRow(
                      context,
                      expense,
                      state,
                      ranked: true,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: AppSizes.fabClearance)),
    ];
  }

  /// The one currency a day's total can be shown in: the screen's, or for a
  /// combined view that mixes currencies, the day's own when all of its
  /// expenses share one. Null means the day gets no total.
  (bool, String?) _groupTotalCurrency(
    ExpenseGroup group,
    ExpenseHistoryState state,
  ) {
    if (!state.mixesCurrencies) return (true, state.displayCurrency);
    final codes = {
      for (final e in group.expenses) state.budgetMap[e.budgetId]?.currency,
    };
    if (codes.length == 1 && codes.single != null) return (true, codes.single);
    return (false, null);
  }

  /// One day on the line: its header, then its rows indented 60 dp past
  /// the line, latest first, with hairlines between them (spec §3.3 items
  /// 4 and 5).
  Widget _buildGroup(
    BuildContext context,
    ExpenseGroup group,
    List<ActivityExtra> extras,
    ExpenseHistoryState state, {
    required DateTime? today,
    required bool isFirst,
  }) {
    final line = context.line;
    final (showTotal, currency) = _groupTotalCurrency(group, state);
    final hairline = BoxDecoration(
      border: Border(top: BorderSide(color: line.hair)),
    );
    final rows = <Widget>[
      for (final expense in group.expenses)
        DecoratedBox(
          key: ValueKey('row_${expense.id}'),
          decoration: hairline,
          child: _buildExpenseRow(context, expense, state),
        ),
      for (final extra in extras)
        DecoratedBox(
          key: ValueKey('row_${_extraKey(extra)}'),
          decoration: hairline,
          child: ActivityExtraRow(
            key: ValueKey(_extraKey(extra)),
            extra: extra,
            onTap: switch (extra) {
              TabPaymentExtra(:final tabId) => () => context.pushUnique(
                '${AppRouter.payLaterPath}/$tabId',
              ),
              BudgetMarkerExtra() => null,
            },
          ),
        ),
    ];
    // Date headers stay put; only the rows animate.
    return Padding(
      key: ValueKey<String>(_groupKey(group)),
      padding: const EdgeInsets.only(right: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExpenseGroupHeader(
            group: group,
            currency: currency,
            showTotal: showTotal,
            dayTarget: _dayTargetFor(group, state),
            extraCount: extras.length,
            today: today,
            isFirst: isFirst,
            narrowed: state.query.isNotEmpty || state.filter.isActive,
          ),
          if (rows.isNotEmpty)
            Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    left: ExpenseGroupHeader.markerColumn,
                    bottom: AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: rows,
                  ),
                ),
                Positioned(
                  left: ExpenseGroupHeader.lineLeft,
                  width: ExpenseGroupHeader.lineWidth,
                  top: 0,
                  bottom: 0,
                  child: ColoredBox(color: line.spent),
                ),
              ],
            ),
          // The mockup's 8 dp below each day, on the line.
          Stack(
            children: [
              const SizedBox(height: AppSpacing.sm),
              Positioned(
                left: ExpenseGroupHeader.lineLeft,
                width: ExpenseGroupHeader.lineWidth,
                top: 0,
                bottom: 0,
                child: ColoredBox(color: line.spent),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The active budget's target for [group]'s day, in the single-budget
  /// view (a combined view mixes budgets, so no one target applies).
  static DayTarget? _dayTargetFor(
    ExpenseGroup group,
    ExpenseHistoryState state,
  ) {
    final date = group.date;
    if (date == null || state.isCombinedMode) return null;
    return state.dayTargets[DateTime(date.year, date.month, date.day)];
  }

  static String _extraKey(ActivityExtra x) => switch (x) {
    TabPaymentExtra(:final id) => 'tabPayment_$id',
    BudgetMarkerExtra(:final budgetId, :final started) =>
      'budget_${budgetId}_${started ? 'start' : 'end'}',
  };

  static String _groupKey(ExpenseGroup group) {
    final date = group.date;
    if (date == null) return 'group_${group.type.name}';
    return 'group_${date.year}-${date.month}-${date.day}';
  }

  Widget _buildExpenseRow(
    BuildContext context,
    ExpenseEntity expense,
    ExpenseHistoryState state, {
    bool ranked = false,
  }) {
    final category = _findCategory(state.categories, expense.categoryId);
    final budget = state.isCombinedMode
        ? state.budgetMap[expense.budgetId]
        : null;
    final currency = budget?.currency ?? state.budgetCurrency;
    final enterIndex = _entering[expense.id];

    return FadeSlideIn(
      key: ValueKey('enter_${expense.id}'),
      animate: enterIndex != null,
      // Stagger by arrival order (a handful of new rows cascade briefly),
      // not by position in the whole list.
      index: enterIndex ?? 0,
      child: _buildDismissibleRow(
        context,
        expense,
        state,
        category,
        budget,
        currency,
        ranked: ranked,
      ),
    );
  }

  Widget _buildDismissibleRow(
    BuildContext context,
    ExpenseEntity expense,
    ExpenseHistoryState state,
    ExpenseCategory? category,
    BudgetEntity? budget,
    String? currency, {
    bool ranked = false,
  }) {
    final theme = Theme.of(context);
    // The underlay is ink, not crimson: crimson is kept for over.
    final underInk = theme.colorScheme.onSurface;
    final onInk = theme.scaffoldBackgroundColor;
    return Builder(
      builder: (rowContext) {
        Offset? origin() => _centreOf(rowContext);
        return _BackTint(
          play: _tinted.contains(expense.id),
          child: SwipeToDelete(
            key: Key(
              _swipes.containsKey(expense.id)
                  ? 'dismiss_${expense.id}_${_swipes[expense.id]}'
                  : 'dismiss_${expense.id}',
            ),
            // Past the point where letting go asks: a tick you can feel and
            // a nudge of the bin, before letting go.
            onReached: () {
              AppHaptics.threshold();
              _binNudges
                  .putIfAbsent(expense.id, () => ValueNotifier(0))
                  .value++;
            },
            confirm: () => _confirmSwipe(expense, origin()),
            onDeleted: () => _deleteWithUndo(
              expense,
              undoable: !_confirmedDeletes.remove(expense.id),
            ),
            background: Container(
              alignment: AlignmentDirectional.centerEnd,
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.lg),
              decoration: BoxDecoration(
                color: underInk,
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Delete',
                    style: theme.textTheme.labelLarge?.copyWith(color: onInk),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _BinNudge(
                    trigger: _binNudges.putIfAbsent(
                      expense.id,
                      () => ValueNotifier(0),
                    ),
                    child: Icon(Icons.delete_rounded, color: onInk),
                  ),
                ],
              ),
            ),
            child: ExpenseHistoryItem(
              expense: expense,
              category: category,
              budgetName: budget?.name,
              tabName: state.extras.tabNameByExpense[expense.id],
              // One list across days: each row says its day, not its time.
              when: ranked ? AppDates.weekday(expense.date) : null,
              currency: currency,
              matchedTag: state.searchTagOf(expense),
              onInfoTap: state.isCombinedMode
                  ? () => BudgetInfoBottomSheet.show(
                      context: context,
                      expense: expense,
                      budget: budget,
                      categoryName: category?.name,
                    )
                  : null,
              onTap: () => _openExpense(expense.id),
              selected: _shownPickId == null
                  ? null
                  : expense.id == _shownPickId,
              onLongPress: () =>
                  _showRowActions(expense, category, budget, origin: origin),
              onDelete: () => _deleteAsked(expense, origin()),
            ),
          ),
        );
      },
    );
  }

  /// Short confirmations, the same words the other screens use.
  static String _quietMessage(ExpenseState state) {
    if (state.status != ExpenseBlocStatus.success) return state.message!;
    return switch (state.lastAction) {
      ExpenseAction.created => 'Expense added',
      ExpenseAction.updated => 'Expense updated',
      ExpenseAction.deleted => 'Expense deleted',
      ExpenseAction.restored => 'Expense is back',
      ExpenseAction.none => state.message!,
    };
  }

  // ── Info copy ────────────────────────────────────────────────────────────

  InfoContent _expenseListInfo(ExpenseHistoryState state) {
    if (state.isCombinedMode) {
      return const InfoContent(
        title: 'Combined expenses',
        whatIsThis:
            'One list showing the expenses of every budget you selected, '
            'so you can compare or review them together. Your budgets '
            'themselves are not merged: each keeps its own amount, period '
            "and Today's Safe Spending.",
        howIsItCalculated:
            'Expenses from the selected budgets are loaded into a single '
            'list, grouped by day and sorted the way you choose. The line '
            'under the chips counts and totals the expenses shown after '
            'search and filters.',
        additionalNotes:
            '• Every expense still belongs to its original budget. The tag '
            'on each row shows which one\n'
            "• Tap the info icon on a row to see the expense's budget, "
            'category, amount, date and time\n'
            '• Only budgets that are not archived can be selected\n'
            '• Search, filters and sorting work across all selected budgets\n'
            '• Open the budget menu under the title to change the budgets '
            'or go back to your active budget',
      );
    }
    return const InfoContent(
      title: 'Spending',
      whatIsThis:
          'Every expense in your active budget. By day puts them one day at '
          'a time on the line: each day says what was spent against that '
          'day’s amount and whether it ended under or over. By category '
          'ranks where the money went. Tap the budget’s name under the title '
          'to switch budget or view budgets together.',
      howIsItCalculated:
          'A day’s amount is that day’s Safe Spending: what was free to '
          'spend that morning shared over the days left. Under or over is '
          'that amount minus what the day spent. With a filter or search '
          'on, each day says how much of its spending is shown.',
      additionalNotes:
          '• The category chips and Sort and filter narrow the list; the line '
          'under the chips says how many expenses are shown, and Clear '
          'filters ends it\n'
          '• Highest and lowest amount rank one list across every day\n'
          '• Each expense belongs to one budget and counts toward that '
          'budget’s Today’s Safe Spending\n'
          '• Swipe an expense left to delete it: it asks first, and Undo is '
          'offered for 4 seconds after\n'
          '• Press and hold an expense to edit, duplicate, move or delete it',
    );
  }
}

enum _BudgetMenuAction { switchBudget, combine, single, info }

/// The budget the list follows, under the title, as a menu: switch the
/// active budget, view several budgets together, or go back to one.

class _BudgetMenu extends StatelessWidget {
  final ExpenseHistoryState state;
  final VoidCallback onSwitchBudget;
  final VoidCallback onCombine;
  final VoidCallback onSingle;
  final VoidCallback onInfo;

  const _BudgetMenu({
    required this.state,
    required this.onSwitchBudget,
    required this.onCombine,
    required this.onSingle,
    required this.onInfo,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final combined = state.isCombinedMode;
    final label = combined
        ? (state.selectedBudgetsLabel.isEmpty
              ? 'Choose budgets'
              : state.selectedBudgetsLabel)
        : (state.budgetName ?? 'No active budget');
    return PopupMenuButton<_BudgetMenuAction>(
      key: const Key('viewModeToggle'),
      tooltip: combined ? 'Budgets shown' : 'Budget shown',
      position: PopupMenuPosition.under,
      popUpAnimationStyle: AppMotion.menuStyle(context),
      onSelected: (action) => switch (action) {
        _BudgetMenuAction.switchBudget => onSwitchBudget(),
        _BudgetMenuAction.combine => onCombine(),
        _BudgetMenuAction.single => onSingle(),
        _BudgetMenuAction.info => onInfo(),
      },
      itemBuilder: (context) => [
        if (!combined) ...[
          const PopupMenuItem(
            value: _BudgetMenuAction.switchBudget,
            child: ListTile(
              leading: Icon(Icons.swap_horiz_rounded),
              title: Text('Switch budget'),
            ),
          ),
          const PopupMenuItem(
            value: _BudgetMenuAction.combine,
            child: ListTile(
              leading: Icon(Icons.layers_outlined),
              title: Text('View budgets together'),
            ),
          ),
        ] else ...[
          const PopupMenuItem(
            value: _BudgetMenuAction.combine,
            child: ListTile(
              leading: Icon(Icons.checklist_rounded),
              title: Text('Change budgets'),
            ),
          ),
          const PopupMenuItem(
            value: _BudgetMenuAction.single,
            child: ListTile(
              leading: Icon(Icons.account_balance_wallet_outlined),
              title: Text('Back to the active budget'),
            ),
          ),
        ],
        const PopupMenuItem(
          value: _BudgetMenuAction.info,
          child: ListTile(
            leading: Icon(Icons.info_outline_rounded),
            title: Text('About this list'),
          ),
        ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (combined) ...[
              Icon(
                Icons.layers_rounded,
                size: AppSizes.iconSm,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.expand_more_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// The swipe's bin: when [trigger] changes it dips to 0.85 and comes back
/// over 160 ms on [AppMotion.lineOut]; still under reduced motion.
class _BinNudge extends StatefulWidget {
  final ValueListenable<int> trigger;
  final Widget child;

  const _BinNudge({required this.trigger, required this.child});

  @override
  State<_BinNudge> createState() => _BinNudgeState();
}

class _BinNudgeState extends State<_BinNudge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: AppMotion.crossFade,
      value: 1,
    );
    widget.trigger.addListener(_nudge);
  }

  @override
  void didUpdateWidget(_BinNudge old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) {
      old.trigger.removeListener(_nudge);
      widget.trigger.addListener(_nudge);
    }
  }

  void _nudge() {
    if (!AppMotion.isReduced(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    widget.trigger.removeListener(_nudge);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _c.drive(
      Tween<double>(
        begin: 0.85,
        end: 1,
      ).chain(CurveTween(curve: AppMotion.lineOut)),
    ),
    child: widget.child,
  );
}

/// A row back from an Undo: it tints with the raised colour and clears
/// over 200 ms ([AppMotion.standard], ease out) when [play] is set as it
/// appears; with reduced motion it simply appears.
class _BackTint extends StatefulWidget {
  final bool play;
  final Widget child;

  const _BackTint({required this.play, required this.child});

  @override
  State<_BackTint> createState() => _BackTintState();
}

class _BackTintState extends State<_BackTint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.play && _c.value == 1 && !_c.isAnimating) _start();
  }

  @override
  void didUpdateWidget(_BackTint old) {
    super.didUpdateWidget(old);
    if (widget.play && !old.play) _start();
  }

  void _start() {
    if (AppMotion.isReduced(context)) return;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final raised = context.line.raised;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        // The same box at rest (clear), so the row below keeps its state.
        final t = AppMotion.lineOut.transform(_c.value);
        return DecoratedBox(
          key: const Key('rowBackTint'),
          decoration: BoxDecoration(
            color: t >= 1 ? null : raised.withValues(alpha: raised.a * (1 - t)),
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: child,
        );
      },
    );
  }
}

/// A category's row in By category: its rank and figures.
class _RankEntry {
  final int rank;
  final CategoryAnalytics analytics;

  const _RankEntry(this.rank, this.analytics);
}
