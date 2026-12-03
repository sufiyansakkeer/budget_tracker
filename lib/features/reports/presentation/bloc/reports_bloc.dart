import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/report_budget_days.dart';
import '../../domain/entities/report_failure.dart';
import '../../domain/services/report_insight_generator.dart';
import '../../domain/usecases/get_report_data_usecase.dart';
import '../../../../core/events/refresh_bus.dart';
import 'reports_event.dart';
import 'reports_state.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../../domain/entities/report_period.dart';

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
  /// target and the forecast) as of a moment, for C4's Day by day. Read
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
    // forecast (C4's Day by day).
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
      final follows = await _hasActiveBudget();
      // A period chosen meanwhile wins over the opening default.
      if (_loadToken != before) return;
      if (follows) emit(state.copyWith(followsBudget: true));
    }
    await _load(emit, showLoading: false);
  }

  /// Whether an active budget can be read, for opening on "This budget".
  Future<bool> _hasActiveBudget() async {
    final repository = budgetRepository;
    if (repository == null) return false;
    try {
      return await repository.getActiveBudget() != null;
    } catch (e) {
      debugPrint('[error] Reading the active budget for reports: $e');
      return false;
    }
  }

  Future<void> _onRefresh(
    ReportsRefresh event,
    Emitter<ReportsState> emit,
  ) async {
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
        followsBudget: false,
        clearBudget: true,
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
        status: ReportsStatus.loading,
        clearError: true,
      ),
    );
    await _load(emit, showLoading: false);
  }

  /// The active budget's period as a custom range: from its start to today,
  /// or to its end once it has ended. Days after today are left out, so the
  /// daily average is over days that have happened. Null when there is no
  /// active budget; throws when it cannot be read.
  Future<(BudgetEntity, DateTime, DateTime)?> _budgetRange() async {
    final repository = budgetRepository;
    if (repository == null) return null;
    final budget = await repository.getActiveBudget();
    if (budget == null) return null;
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

  Future<void> _onFilterChanged(
    ReportsFilterChanged event,
    Emitter<ReportsState> emit,
  ) async {
    emit(
      state.copyWith(
        filter: event.filter,
        status: ReportsStatus.loading,
        clearError: true,
      ),
    );
    await _load(emit, showLoading: false);
  }

  Future<void> _load(
    Emitter<ReportsState> emit, {
    required bool showLoading,
  }) async {
    final token = ++_loadToken;
    if (showLoading) {
      emit(state.copyWith(status: ReportsStatus.refreshing, clearError: true));
    }

    // "This budget" follows the active budget: its range is read again on
    // every load, so a budget switch or an edit to its dates moves it.
    if (state.followsBudget) {
      final (BudgetEntity, DateTime, DateTime)? resolved;
      try {
        resolved = await _budgetRange();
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
      final (budget, start, end) = resolved;
      emit(
        state.copyWith(
          period: ReportPeriod.custom,
          customStart: start,
          customEnd: end,
          budget: budget,
        ),
      );
    }

    // Read alongside the report: the screen names the budget the report
    // is limited to.
    final activeBudget = state.followsBudget
        ? Future.value(state.budget)
        : _activeBudget();
    final result = await getReportDataUseCase(
      period: state.period,
      filter: state.filter,
      customStart: state.customStart,
      customEnd: state.customEnd,
      referenceDate: clock(),
      // "This budget" is compared with the start of the previous budget.
      budget: state.followsBudget ? state.budget : null,
    );
    final active = await activeBudget;
    final days = await _budgetDays(active);
    if (token != _loadToken) return;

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
            activeBudget: active,
            clearActiveBudget: active == null,
          ),
        );
      case ReportSuccess(:final data):
        final insights = insightGenerator.generate(data);
        emit(
          state.copyWith(
            status: ReportsStatus.loaded,
            data: data,
            insights: insights,
            isEmpty: data.isEmpty,
            clearError: true,
            activeBudget: active,
            clearActiveBudget: active == null,
            budgetDays: days,
            clearBudgetDays: days == null,
          ),
        );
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

  /// The active budget, or null when there is none or it can't be read:
  /// the report loads without it.
  Future<BudgetEntity?> _activeBudget() async {
    try {
      return await budgetRepository?.getActiveBudget();
    } catch (e) {
      debugPrint('[error] Reading the active budget for reports: $e');
      return null;
    }
  }
}
