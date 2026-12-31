import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/report_budget_days.dart';
import '../../domain/entities/report_comparison.dart';
import '../../domain/entities/report_failure.dart';
import '../../domain/services/report_insight_generator.dart';
import '../../domain/usecases/get_report_data_usecase.dart';
import '../../../../core/events/refresh_bus.dart';
import 'reports_event.dart';
import 'reports_state.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../../domain/entities/report_period.dart';
import '../../domain/services/report_budgets.dart';

/// Manages the reports screen: loading, refreshing, period changes, and
/// filters. All calculations happen in [GetReportDataUseCase] /
/// AnalyticsService — the bloc contains no calculation logic.
class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  final GetReportDataUseCase getReportDataUseCase;
  final ReportInsightGenerator insightGenerator;

  /// Reads the active budget for "This budget". Without it that period
  /// cannot be chosen.
  final BudgetRepository? budgetRepository;

  /// "Now" for the budget period's end; replaced in tests.
  final DateTime Function() clock;

  /// Reads a budget's days from the Safe to Spend engine (each day's
  /// target and the forecast) as of a moment, for Day by day. Read
  /// only; null leaves those sections out.
  final Future<ReportBudgetDays?> Function(String budgetId, DateTime now)?
  budgetDays;

  /// Said when "This Budget" is chosen with no active budget.
  static const String noBudgetMessage =
      'There is no active budget to report on.';

  /// Said when "This Budget" is chosen and the active budget can't be read.
  static const String budgetUnreadableMessage =
      "Couldn't load your budget. Try again.";

  StreamSubscription<void>? _refreshSubscription;

  /// Bumped by every load. Events run concurrently, so a slow load (a year)
  /// can finish after a newer one (a week); only the newest may publish.
  int _loadToken = 0;

  /// The budget last shown, and the one shown before it: what the next
  /// budget's chart is set beside ([ReportBudgets.comparison]).
  String? _shownId;
  String? _shownBeforeId;

  /// Whether a budget is set beside another ([ReportsLoad.compareBudgets]).
  bool _compares = false;

  /// Bumped when what was spent, or what is counted, may have changed: a
  /// budget's days read before that are out of date.
  int _daysGeneration = 0;

  /// The generation each budget's days in the state were read in.
  final Map<String, int> _daysReadIn = {};

  /// Budgets whose days couldn't be read for the comparison: they are set
  /// beside another again only once their days arrive.
  final Set<String> _unreadable = {};
  StreamSubscription<void>? _budgetSwitchSubscription;
  StreamSubscription<void>? _dayChangeSubscription;
  StreamSubscription<void>? _billsSubscription;

  ReportsBloc({
    required this.getReportDataUseCase,
    required this.insightGenerator,
    this.budgetRepository,
    this.budgetDays,
    this.clock = DateTime.now,
  }) : super(const ReportsState()) {
    on<ReportsLoad>(_onLoad);
    on<ReportsBudgetPeriodSelected>(_onBudgetPeriodSelected);
    on<ReportsRefresh>(_onRefresh);
    on<ReportsPeriodChanged>(_onPeriodChanged);
    on<ReportsFilterChanged>(_onFilterChanged);

    // Auto-refresh when expenses change so reports stay in sync. Buses
    // notified together (an import, a restore) reload once.
    final refresh = RefreshCoalescer(() {
      if (!isClosed) add(const ReportsRefresh());
    });
    _refreshSubscription = RefreshBuses.expenses.changes.listen(
      (_) => refresh(),
    );

    // Reload when the active budget is switched so reports are scoped to the
    // newly active budget.
    _budgetSwitchSubscription = RefreshBuses.budgets.changes.listen(
      (_) => refresh(),
    );

    // Periods such as "This week" end today, so a new day moves them.
    _dayChangeSubscription = RefreshBuses.day.changes.listen((_) => refresh());

    // Bills set money aside, which moves each day's target and the
    // forecast (Day by day).
    _billsSubscription = RefreshBuses.bills.changes.listen((_) => refresh());
  }

  @override
  Future<void> close() {
    _refreshSubscription?.cancel();
    _budgetSwitchSubscription?.cancel();
    _dayChangeSubscription?.cancel();
    _billsSubscription?.cancel();
    return super.close();
  }

  Future<void> _onLoad(ReportsLoad event, Emitter<ReportsState> emit) async {
    _compares = _compares || event.compareBudgets;
    _daysGeneration++;
    emit(
      state.copyWith(
        status: ReportsStatus.loading,
        period: event.period,
        filter: event.filter,
        clearError: true,
      ),
    );
    if (event.followBudget) {
      final before = _loadToken;
      final opening = await _openingBudget();
      // A period chosen meanwhile wins over the opening default.
      if (_loadToken != before) return;
      if (opening != null) {
        emit(
          state.copyWith(
            followsBudget: true,
            followedBudgetId: opening.id,
            clearFollowed: opening.id == null,
          ),
        );
      }
    }
    await _load(emit, showLoading: false);
  }

  /// The budget to open on: in a new budget's first days the one that
  /// ended before it (`id`), else the active one (`id` null). Null when no
  /// budget is active or it can't be read.
  Future<({String? id})?> _openingBudget() async {
    final repository = budgetRepository;
    if (repository == null) return null;
    try {
      final active = await repository.getActiveBudget();
      if (active == null) return null;
      final review = ReportBudgets.openOn(
        active,
        await repository.getAllBudgets(),
        clock(),
      );
      return (id: review?.id);
    } catch (e) {
      debugPrint('[error] Reading the active budget for reports: $e');
      return null;
    }
  }

  Future<void> _onRefresh(
    ReportsRefresh event,
    Emitter<ReportsState> emit,
  ) async {
    _daysGeneration++;
    await _load(emit, showLoading: true);
  }

  Future<void> _onPeriodChanged(
    ReportsPeriodChanged event,
    Emitter<ReportsState> emit,
  ) async {
    emit(
      state.copyWith(
        period: event.period,
        customStart: event.customStart,
        customEnd: event.customEnd,
        status: ReportsStatus.loading,
        clearError: true,
        // The budget on screen stays with its report until the new one
        // lands (see [_load]).
        followsBudget: false,
        clearFollowed: true,
      ),
    );
    await _load(emit, showLoading: false);
  }

  Future<void> _onBudgetPeriodSelected(
    ReportsBudgetPeriodSelected event,
    Emitter<ReportsState> emit,
  ) async {
    emit(
      state.copyWith(
        followsBudget: true,
        followedBudgetId: event.budgetId,
        clearFollowed: event.budgetId == null,
        status: ReportsStatus.loading,
        clearError: true,
      ),
    );
    await _load(emit, showLoading: false);
  }

  /// The followed budget's period as a custom range: from its start to
  /// today, or to its end once it has ended. Days after today are left
  /// out, so the daily average is over days that have happened. The
  /// followed budget is [ReportsState.followedBudgetId], or the active one
  /// when that is null or gone. Null when there is no active budget.
  (BudgetEntity, DateTime, DateTime)? _budgetRange(_Budgets budgets) {
    final active = budgets.active;
    if (active == null) return null;
    final id = state.followedBudgetId;
    final budget = id == null
        ? active
        : budgets.all.where((b) => b.id == id).firstOrNull ?? active;
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(
      budget.startDate.year,
      budget.startDate.month,
      budget.startDate.day,
    );
    final end = DateTime(
      budget.endDate.year,
      budget.endDate.month,
      budget.endDate.day,
    );
    final last = end.isBefore(today) ? end : today;
    return (budget, start, last.isBefore(start) ? start : last);
  }

  /// The active budget and every budget, read once per load. Throws when
  /// they can't be read.
  Future<_Budgets> _readBudgets() async {
    final repository = budgetRepository;
    if (repository == null) return const _Budgets(null, []);
    final active = await repository.getActiveBudget();
    final all = await repository.getAllBudgets();
    return _Budgets(active, all);
  }

  Future<void> _onFilterChanged(
    ReportsFilterChanged event,
    Emitter<ReportsState> emit,
  ) async {
    _daysGeneration++;
    emit(
      state.copyWith(
        filter: event.filter,
        status: ReportsStatus.loading,
        clearError: true,
      ),
    );
    await _load(emit, showLoading: false);
  }

  /// Loads what was asked for. The budget, its dates and its data are
  /// emitted together: until then the last report stays on screen whole,
  /// never one budget's name over another's figures.
  Future<void> _load(
    Emitter<ReportsState> emit, {
    required bool showLoading,
  }) async {
    final token = ++_loadToken;
    final generation = _daysGeneration;
    if (showLoading) {
      emit(state.copyWith(status: ReportsStatus.refreshing, clearError: true));
    }

    // A budget period is read again on every load, so an edit to its dates
    // moves it. Switching the active budget follows the new one: the
    // budget reviewed before belonged to the old one.
    var budgets = const _Budgets(null, []);
    var period = state.period;
    var start = state.customStart;
    var end = state.customEnd;
    BudgetEntity? shown;
    if (state.followsBudget) {
      final (BudgetEntity, DateTime, DateTime)? resolved;
      try {
        budgets = await _readBudgets();
        final switched =
            state.activeBudget != null &&
            budgets.active?.id != state.activeBudget?.id;
        if (switched) emit(state.copyWith(clearFollowed: true));
        resolved = _budgetRange(budgets);
        if (token != _loadToken) return;
      } catch (e) {
        if (token != _loadToken) return;
        debugPrint('[error] Reading the active budget for reports: $e');
        // Still following the budget, so Retry reads it again.
        emit(
          state.copyWith(
            status: ReportsStatus.error,
            errorMessage: budgetUnreadableMessage,
          ),
        );
        return;
      }
      if (resolved == null) {
        // The budget the report was about is gone, so its report is
        // dropped rather than left under a stale notice (UX-086).
        emit(
          state.copyWith(
            status: ReportsStatus.error,
            errorMessage: noBudgetMessage,
            followsBudget: false,
            clearFollowed: true,
            clearBudget: true,
            // Any reload (a budget chosen, a new day) starts from the
            // calendar month, not the lost budget's dates.
            period: ReportPeriod.thisMonth,
            clearData: true,
            clearActiveBudget: true,
            isEmpty: false,
          ),
        );
        return;
      }
      final (budget, from, to) = resolved;
      period = ReportPeriod.custom;
      start = from;
      end = to;
      shown = budget;
    } else {
      budgets = await _readBudgetsQuietly();
      if (token != _loadToken) return;
      period = state.period;
      start = state.customStart;
      end = state.customEnd;
    }

    final active = budgets.active;
    final result = await getReportDataUseCase(
      period: period,
      filter: state.filter,
      customStart: start,
      customEnd: end,
      referenceDate: clock(),
      // A budget's own period is compared with the previous budget.
      budget: shown,
      // Calendar stretches count every budget they touch.
      acrossBudgets: shown == null,
    );
    final followed = shown ?? active;
    final days = await _budgetDays(followed);
    // Following an ended budget, the running one is handed over to.
    final activeDays =
        active != null && followed != null && followed.id != active.id
        ? await _budgetDays(active)
        : null;
    if (token != _loadToken) return;
    final now = clock();
    final previous = active == null
        ? null
        : ReportBudgets.previous(active, budgets.all);
    final earlier = previous == null
        ? const <BudgetEntity>[]
        : ReportBudgets.before(previous, budgets.all);
    final others = [
      for (final b in budgets.all)
        if (b.id != active?.id && !b.isArchived && ReportBudgets.runsOn(b, now))
          b,
    ];

    switch (result) {
      case ReportError(:final failure):
        // A failed refresh keeps the last report on screen, unless the
        // active budget changed since: that report is another budget's and
        // would read as this one's under its name (UX-086).
        final otherBudget =
            state.data != null && active?.id != state.activeBudget?.id;
        emit(
          state.copyWith(
            status: ReportsStatus.error,
            errorMessage: failure.message,
            isEmpty: false,
            clearData: otherBudget,
            clearBudget: otherBudget,
            activeBudget: active,
            clearActiveBudget: active == null,
          ),
        );
      case ReportSuccess(:final data):
        final insights = insightGenerator.generate(data);
        if (shown != null && shown.id != _shownId) {
          _shownBeforeId = _shownId;
          _shownId = shown.id;
        }
        final other =
            !_compares ||
                shown == null ||
                data.isEmpty ||
                !_drawable(days, shown)
            ? null
            : ReportBudgets.comparison(
                shown,
                shownBeforeId: _shownBeforeId,
                all: budgets.all,
                today: now,
              );
        // Its days may be in hand already: the running budget's, just read
        // for the hand-over, or those of the report being left.
        final fresh = other != null && other.id == active?.id
            ? activeDays
            : null;
        final known = other == null
            ? null
            : fresh ??
                  (other.id == state.budget?.id
                      ? state.budgetDays
                      : other.id == state.comparison?.budget.id
                      ? state.comparison?.days
                      : null);
        final otherDays = _drawable(known, other) ? known : null;
        final current = fresh != null || _daysReadIn[other?.id] == generation;
        // Room is kept for a line on its way, not for one that couldn't be
        // read last time.
        final comparison =
            other == null ||
                (otherDays == null && _unreadable.contains(other.id))
            ? null
            : ReportComparison(budget: other, days: otherDays);
        if (shown != null && days != null) _daysReadIn[shown.id] = generation;
        final isActive = shown?.id == active?.id;
        emit(
          state.copyWith(
            status: ReportsStatus.loaded,
            period: period,
            customStart: start,
            customEnd: end,
            budget: shown,
            clearBudget: shown == null,
            // A followed budget that is gone falls back to the active one.
            followedBudgetId: isActive ? null : shown?.id,
            clearFollowed: shown == null || isActive,
            comparison: comparison,
            clearComparison: comparison == null,
            data: data,
            insights: insights,
            isEmpty: data.isEmpty,
            clearError: true,
            activeBudget: active,
            clearActiveBudget: active == null,
            budgetDays: days,
            clearBudgetDays: days == null,
            activeDays: activeDays,
            clearActiveDays: activeDays == null,
            previousBudget: previous,
            clearPreviousBudget: previous == null,
            earlierBudgets: earlier,
            otherBudgets: others,
          ),
        );
        // The other line is read after the report is out, so it never holds
        // it up; days that are out of date are drawn until then.
        if (other == null || (otherDays != null && current)) return;
        final read = await _budgetDays(other);
        if (token != _loadToken) return;
        final drawable = _drawable(read, other);
        if (drawable) {
          _unreadable.remove(other.id);
          _daysReadIn[other.id] = generation;
        } else {
          _unreadable.add(other.id);
        }
        emit(
          state.copyWith(
            comparison: drawable
                ? ReportComparison(budget: other, days: read)
                : null,
            clearComparison: !drawable,
          ),
        );
    }
  }

  /// Whether [days] are [budget]'s own and enough for a line.
  static bool _drawable(ReportBudgetDays? days, BudgetEntity? budget) =>
      days != null &&
      budget != null &&
      days.safeToSpend?.budgetId == budget.id &&
      days.days.length >= 2;

  /// [period]'s dates as of the bloc's clock, for "Other dates".
  ReportRange rangeOf(ReportPeriod period) => getReportDataUseCase.repository
      .resolveRange(period, referenceDate: clock());

  /// What was spent in [period] across the budgets it touches, for "Other
  /// dates"; null when it can't be read.
  Future<double?> spentIn(ReportPeriod period) async {
    try {
      final result = await getReportDataUseCase(
        period: period,
        referenceDate: clock(),
        acrossBudgets: true,
      );
      return switch (result) {
        ReportSuccess(:final data) => data.overview.totalSpending,
        ReportError() => null,
      };
    } catch (e) {
      debugPrint('[error] Reading a stretch for reports: $e');
      return null;
    }
  }

  /// [budget]'s days from the engine, or null without a reader, a budget,
  /// or when they can't be read: the report loads without them.
  Future<ReportBudgetDays?> _budgetDays(BudgetEntity? budget) async {
    final read = budgetDays;
    if (read == null || budget == null) return null;
    try {
      return await read(budget.id, clock());
    } catch (e) {
      debugPrint('[error] Reading the budget days for reports: $e');
      return null;
    }
  }

  /// The budgets, or none when they can't be read: the report loads
  /// without them.
  Future<_Budgets> _readBudgetsQuietly() async {
    try {
      return await _readBudgets();
    } catch (e) {
      debugPrint('[error] Reading the budgets for reports: $e');
      return const _Budgets(null, []);
    }
  }
}

/// The active budget and every budget, as read for one load.
class _Budgets {
  final BudgetEntity? active;
  final List<BudgetEntity> all;

  const _Budgets(this.active, this.all);
}
