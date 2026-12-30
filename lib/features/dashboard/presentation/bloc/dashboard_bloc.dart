import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../budget/domain/entities/budget_error.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../../../budget/domain/usecases/get_budget_summary_usecase.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../bills/domain/repository/bill_repository.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../../budget/domain/services/next_period_dates.dart';
import '../../domain/entities/budget_daily_limit_entity.dart';
import '../../domain/entities/recent_expense_entity.dart';
import '../../domain/entities/today_expense.dart';
import '../../domain/services/bill_occurrence_enumerator.dart';
import '../../domain/services/next_period_planner.dart';
import '../../domain/services/unlinked_occurrences.dart';
import '../../domain/usecases/get_day_targets_usecase.dart';
import '../../domain/usecases/get_recent_expenses_usecase.dart';
import '../../domain/usecases/get_safe_to_spend_usecase.dart';
import '../../domain/usecases/get_smart_insights_usecase.dart';
import '../../domain/usecases/get_spending_targets_usecase.dart';
import '../../domain/usecases/get_spending_pace_usecase.dart';
import '../../domain/usecases/get_today_expenses_usecase.dart';
import '../../domain/usecases/get_repeat_purchases_usecase.dart';
import '../../domain/entities/repeat_purchase.dart';
import '../../domain/entities/spending_pace.dart';
import '../../../pay_later/domain/entities/pay_later_failure.dart';
import '../../../pay_later/domain/entities/pay_later_overview.dart';
import '../../../pay_later/domain/usecases/get_pay_later_overview_usecase.dart';
import '../../../loans/domain/services/loan_ledger.dart';
import '../../../loans/domain/usecases/get_loans_usecase.dart';
import '../line/line_stop.dart';
import '../../../../core/events/refresh_bus.dart';
import 'dashboard_event.dart';
import 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final GetBudgetSummaryUseCase getBudgetSummaryUseCase;
  final GetRecentExpensesUseCase getRecentExpensesUseCase;
  final GetSmartInsightsUseCase getSmartInsightsUseCase;
  final GetSpendingTargetsUseCase getSpendingTargetsUseCase;
  final GetSafeToSpendUseCase getSafeToSpendUseCase;
  final BudgetRepository budgetRepository;
  final BillRepository billRepository;

  /// Optional: without it the dashboard simply shows no pace chart.
  final GetSpendingPaceUseCase? getSpendingPaceUseCase;

  /// Home's read-only selectors. Each is optional: without it the
  /// matching [DashboardLoaded] field is simply empty.
  ///
  /// Every expense of the active budget today ([DashboardLoaded.todayExpenses]).
  final GetTodayExpensesUseCase? getTodayExpensesUseCase;

  /// The per-day targets ([DashboardLoaded.dayTargets]).
  final GetDayTargetsUseCase? getDayTargetsUseCase;

  /// The days before today that "Record again" is worked out from
  /// ([DashboardLoaded.repeatPurchases]).
  final GetRepeatPurchasesUseCase? getRepeatPurchasesUseCase;

  /// Pay later, for each today expense's tab name and the settle-up stops
  /// on the line ([DashboardLoaded.lineStops]).
  final GetPayLaterOverviewUseCase? getPayLaterOverviewUseCase;

  /// Loans, for what an ended budget's next period keeps aside.
  final GetLoansUseCase? getLoansUseCase;

  /// Decides which bill occurrences no budget sets aside (not-linked stops).
  final BillOccurrenceEnumerator billOccurrenceEnumerator;

  /// Works out an ended budget's next period ([DashboardNotRunning.nextPeriod]).
  final SafeToSpendCalculator safeToSpendCalculator;

  /// The currency a budget created on Home starts in.
  final String Function() appCurrency;

  /// Source of "today" (time of day stripped once per load). Tests inject a
  /// fixed clock.
  final DateTime Function() _clock;

  DashboardBloc({
    required this.getBudgetSummaryUseCase,
    required this.getRecentExpensesUseCase,
    required this.getSmartInsightsUseCase,
    required this.getSpendingTargetsUseCase,
    required this.getSafeToSpendUseCase,
    required this.budgetRepository,
    required this.billRepository,
    this.getSpendingPaceUseCase,
    this.getTodayExpensesUseCase,
    this.getDayTargetsUseCase,
    this.getRepeatPurchasesUseCase,
    this.getPayLaterOverviewUseCase,
    this.getLoansUseCase,
    this.billOccurrenceEnumerator = const BillOccurrenceEnumerator(),
    SafeToSpendCalculator? safeToSpendCalculator,
    String Function()? appCurrency,
    DateTime Function()? clock,
  }) : safeToSpendCalculator =
           safeToSpendCalculator ??
           SafeToSpendCalculator(BudgetCalculationService()),
       appCurrency = appCurrency ?? _inr,
       _clock = clock ?? DateTime.now,
       super(const DashboardInitial()) {
    on<DashboardLoadData>(_onLoadData);
    on<DashboardRefresh>(_onRefresh);

    // Auto-refresh when expenses change (created, updated, or deleted).
    // Buses notified together (a bill payment, an import) reload once.
    final refresh = RefreshCoalescer(() {
      if (!isClosed) add(const DashboardRefresh());
    });
    _refreshSubscription = RefreshBuses.expenses.changes.listen(
      (_) => refresh(),
    );
    _budgetSwitchSubscription = RefreshBuses.budgets.changes.listen(
      (_) => refresh(),
    );
    _billRefreshSubscription = RefreshBuses.bills.changes.listen(
      (_) => refresh(),
    );

    // A new calendar day: today's amount, "Spent today" and the day count
    // all move, even though no data changed.
    _dayChangeSubscription = RefreshBuses.day.changes.listen((_) => refresh());

    // A tab's name, settle-up day or purchases change Home's tab names and
    // settle-up stops.
    if (getPayLaterOverviewUseCase != null) {
      _payLaterSubscription = RefreshBuses.payLater.changes.listen(
        (_) => refresh(),
      );
    }

    // Money lent, borrowed or paid back changes what is left to spend.
    _loansSubscription = RefreshBuses.loans.changes.listen((_) => refresh());
  }

  static String _inr() => 'INR';

  StreamSubscription<void>? _refreshSubscription;
  StreamSubscription<void>? _budgetSwitchSubscription;
  StreamSubscription<void>? _billRefreshSubscription;
  StreamSubscription<void>? _dayChangeSubscription;
  StreamSubscription<void>? _payLaterSubscription;
  late final StreamSubscription<void> _loansSubscription;

  @override
  Future<void> close() {
    _refreshSubscription?.cancel();
    _budgetSwitchSubscription?.cancel();
    _billRefreshSubscription?.cancel();
    _dayChangeSubscription?.cancel();
    _payLaterSubscription?.cancel();
    _loansSubscription.cancel();
    return super.close();
  }

  /// Whether a dashboard (running or not) is on screen, so a refresh keeps
  /// it instead of flashing the skeleton or the error view.
  bool get _hasContent =>
      state is DashboardLoaded || state is DashboardNotRunning;

  /// Incremented by every load. Three buses can each trigger a refresh
  /// while another is in flight; only the latest load may publish, or an
  /// older result landing last would make the numbers animate backwards.
  int _loadToken = 0;

  Future<void> _onLoadData(
    DashboardLoadData event,
    Emitter<DashboardState> emit,
  ) async {
    emit(const DashboardLoading());
    await _load(emit);
  }

  Future<void> _onRefresh(
    DashboardRefresh event,
    Emitter<DashboardState> emit,
  ) async {
    try {
      // Keep the current content on screen while refreshing so the dashboard
      // never flashes back to a skeleton after adding an expense. Only the
      // first load shows the skeleton.
      if (!_hasContent) {
        emit(const DashboardLoading());
      }
      await _load(emit);
    } finally {
      event.completion?.complete();
    }
  }

  /// Loads everything the dashboard shows. A failure anywhere in the
  /// storage stack becomes a [DashboardError] with the real message rather
  /// than an unhandled exception that would leave the screen on its loading
  /// skeleton forever with nothing in the log. A failed *refresh* keeps the
  /// data already on screen instead of swapping the whole page for the
  /// error view.
  Future<void> _load(Emitter<DashboardState> emit) async {
    final token = ++_loadToken;
    try {
      await _loadOrThrow(emit, isCurrent: () => token == _loadToken);
    } catch (error, stackTrace) {
      developer.log(
        '[Dashboard] Failed to load dashboard data',
        name: 'Dashboard',
        error: error,
        stackTrace: stackTrace,
      );
      if (token != _loadToken || _hasContent) return;
      emit(DashboardError(message: 'Could not load your dashboard: $error'));
    }
  }

  Future<void> _loadOrThrow(
    Emitter<DashboardState> emit, {
    required bool Function() isCurrent,
  }) async {
    // One "today" for every figure in this load: the summary, every
    // budget's safe-to-spend, recent expenses and upcoming bills.
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);

    final activeId = await budgetRepository.getActiveBudgetId();
    if (!isCurrent()) return;
    if (activeId == null) {
      final empty = await _empty(today);
      if (isCurrent()) emit(empty);
      return;
    }

    final budgetResult = await getBudgetSummaryUseCase(
      budgetId: activeId,
      referenceDate: today,
    );
    if (!isCurrent()) return;

    switch (budgetResult) {
      case BudgetError(:final failure):
        if (failure.type == BudgetErrorType.invalidDate) {
          // Today is outside the active budget's period.
          await _loadNotRunning(
            emit,
            activeId: activeId,
            today: today,
            isCurrent: isCurrent,
          );
          return;
        }
        final resolved = _resolveErrorState(failure);
        final shown = resolved is DashboardEmpty
            ? await _empty(today)
            : resolved;
        if (isCurrent()) emit(shown);
        return;

      case BudgetSuccess(:final data):
        // Independent reads run together. Only the recent expenses may
        // fail the load (as before); every other read recovers on its own.
        final loads = await Future.wait<Object?>([
          getRecentExpensesUseCase(budgetId: activeId, referenceDate: today),
          _billsSection(today),
          _perBudgetLimits(today),
          _todayExpenses(activeId, today),
          _dayTargets(activeId, today),
          _lineInputs(),
          _daysBefore(activeId, today),
        ]);
        final recentExpenses = loads[0] as List<RecentExpenseEntity>;
        final (upcomingBills, hasBills) = loads[1] as (List<BillEntity>?, bool);
        final perBudget = loads[2] as PerBudgetSpendingTargetSuccess?;
        final todayRows = loads[3] as List<RecentExpenseEntity>;
        final dayTargets = loads[4] as Map<DateTime, DayTarget>;
        final lineInputs = loads[5] as _LineInputs;
        final daysBefore = loads[6] as List<RecentExpenseEntity>;

        // Load per-budget daily spending limits (primary data source).
        List<BudgetDailyLimitEntity> budgetDailyLimits = [];
        SafeToSpendEntity? activeSafeToSpend;
        if (perBudget != null) {
          budgetDailyLimits = perBudget.budgetLimits;
          for (final limit in budgetDailyLimits) {
            if (limit.budgetId == activeId) {
              activeSafeToSpend = limit.safeToSpend;
              break;
            }
          }
        }

        // Archived budgets get no daily figure: Home sets up a new budget
        // from it instead. Figures that failed to compute (a retry can fix
        // them) still show the running budget, named, with what is known.
        final unworked = activeSafeToSpend == null
            ? await _budgetById(activeId)
            : null;
        final archived = unworked != null && unworked.isArchived
            ? unworked
            : null;
        if (archived != null) {
          final empty = await _empty(today, archived: archived);
          if (isCurrent()) emit(empty);
          return;
        }

        final spendingPace = await _spendingPace(activeSafeToSpend);

        final insights = getSmartInsightsUseCase(
          data,
          budgetDailyLimits: budgetDailyLimits,
          safeToSpend: activeSafeToSpend,
        );

        // A newer load started while this one was awaiting; let it publish.
        if (!isCurrent()) return;

        final overview = lineInputs.overview;
        final line = activeSafeToSpend == null
            ? null
            : _lineStops(activeSafeToSpend, activeId, lineInputs);
        emit(
          DashboardLoaded(
            budgetSummary: data,
            recentExpenses: recentExpenses,
            insights: insights,
            upcomingBills: upcomingBills ?? const [],
            upcomingBillsUnavailable: upcomingBills == null,
            hasBills: hasBills,
            budgetDailyLimits: budgetDailyLimits,
            activeBudgetId: activeId,
            spendingPace: spendingPace,
            todayExpenses: [
              for (final expense in todayRows)
                TodayExpense(
                  expense: expense,
                  tabName: overview?.tabForPurchase(expense.id)?.name,
                ),
            ],
            dayTargets: dayTargets,
            lineStops: line?.stops ?? const [],
            unlinkedToday: line?.dueToday ?? const [],
            activeBudget: unworked,
            today: today,
            spentToday: activeSafeToSpend == null
                ? _plainSpentToday(
                    todayRows.isNotEmpty ? todayRows : recentExpenses,
                    today,
                    unworked?.currency ?? data.currency,
                  )
                : null,
            repeatPurchases: RepeatPurchase.pick(
              before: daysBefore,
              todays: todayRows,
              tabOf: (id) {
                final tab = overview?.tabForPurchase(id);
                return tab == null || tab.isArchived
                    ? null
                    : (id: tab.id, name: tab.name);
              },
            ),
          ),
        );
    }
  }

  /// What was spent on [today] without the engine's figures: [expenses]
  /// on that day that pay no bill, summed in [currency]'s minor units.
  static double _plainSpentToday(
    List<RecentExpenseEntity> expenses,
    DateTime today,
    String currency,
  ) {
    final money = MoneyMath.forCurrency(currency);
    final day = today.dateOnly;
    return money.toAmount(
      money.sumUnits([
        for (final e in expenses)
          if (e.billId == null && e.date.dateOnly == day) e.amount,
      ]),
    );
  }

  /// Budget [budgetId]'s expenses on the days before [today] that "Record
  /// again" looks at; empty when there is no use case or they cannot be
  /// read (Home then offers nothing to record again).
  Future<List<RecentExpenseEntity>> _daysBefore(
    String budgetId,
    DateTime today,
  ) async {
    final useCase = getRepeatPurchasesUseCase;
    if (useCase == null) return const [];
    try {
      return await useCase(budgetId: budgetId, today: today);
    } catch (error, stackTrace) {
      _logRecovered('Could not read the days before today', error, stackTrace);
      return const [];
    }
  }

  /// The upcoming bills (null when unreadable) and whether any bill exists.
  Future<(List<BillEntity>?, bool)> _billsSection(DateTime today) async {
    final upcoming = await _upcomingBills(today);
    return (upcoming, await _hasBills(upcoming));
  }

  /// Every expense of budget [budgetId] on [today], oldest first; empty
  /// when there is no use case or it cannot be read.
  Future<List<RecentExpenseEntity>> _todayExpenses(
    String budgetId,
    DateTime today,
  ) async {
    final useCase = getTodayExpensesUseCase;
    if (useCase == null) return const [];
    try {
      return await useCase(budgetId: budgetId, day: today);
    } catch (error, stackTrace) {
      _logRecovered('Could not read today\'s expenses', error, stackTrace);
      return const [];
    }
  }

  /// Budget [budgetId]'s target per day up to [today]; empty when there is
  /// no use case or it cannot be read.
  Future<Map<DateTime, DayTarget>> _dayTargets(
    String budgetId,
    DateTime today,
  ) async {
    final useCase = getDayTargetsUseCase;
    if (useCase == null) return const {};
    try {
      return await useCase(budgetId, referenceDate: today);
    } catch (error, stackTrace) {
      _logRecovered('Could not read the day targets', error, stackTrace);
      return const {};
    }
  }

  /// What the line's stops are built from beyond the engine result. Each
  /// read recovers on its own (null), so one failure loses only its stops.
  Future<_LineInputs> _lineInputs() async {
    final reads = await Future.wait<Object?>([
      _recover('Could not read bills for the line', billRepository.getBills),
      _recover(
        'Could not read budgets for the line',
        budgetRepository.getAllBudgets,
      ),
      _payLaterOverview(),
      _recover(
        'Could not read loans for the next period',
        () async => await getLoansUseCase?.call() ?? const <LoanLedger>[],
      ),
    ]);
    return _LineInputs(
      bills: reads[0] as List<BillEntity>?,
      budgets: reads[1] as List<BudgetEntity>?,
      overview: reads[2] as PayLaterOverview?,
      loans: reads[3] as List<LoanLedger>?,
    );
  }

  /// The Pay later overview, or null when there is no use case or it
  /// cannot be read.
  Future<PayLaterOverview?> _payLaterOverview() async {
    final useCase = getPayLaterOverviewUseCase;
    if (useCase == null) return null;
    final result = await _recover('Could not read Pay later', useCase.call);
    switch (result) {
      case PayLaterSuccess(:final data):
        return data;
      case PayLaterError(:final failure):
        developer.log(
          '[Dashboard] Could not read Pay later: ${failure.message}',
          name: 'Dashboard',
        );
        return null;
      case null:
        return null;
    }
  }

  /// [read]'s result, or null (logged) when it throws.
  Future<T?> _recover<T>(String what, Future<T> Function() read) async {
    try {
      return await read();
    } catch (error, stackTrace) {
      _logRecovered(what, error, stackTrace);
      return null;
    }
  }

  /// The stops on the active budget's line, and the not-linked bills due
  /// today or overdue (which the line, starting tomorrow, can't hold). Reads [entity];
  /// changes nothing. If building them fails, only the end stop is kept.
  ({List<LineStop> stops, List<LineStop> dueToday}) _lineStops(
    SafeToSpendEntity entity,
    String activeId,
    _LineInputs inputs,
  ) {
    try {
      final bills = inputs.bills;
      final budgets = inputs.budgets;
      BudgetEntity? active;
      for (final budget in budgets ?? const <BudgetEntity>[]) {
        if (budget.id == activeId) active = budget;
      }
      final committedIds = {for (final c in entity.commitments) c.billId};
      final occurrences = bills == null || budgets == null || active == null
          ? const <(DateTime, BillEntity)>[]
          : unlinkedOccurrences(
              enumerator: billOccurrenceEnumerator,
              budget: active,
              bills: bills,
              budgetsById: {for (final b in budgets) b.id: b},
              today: entity.today,
            );
      return (
        stops: buildLineStops(
          entity: entity,
          billsById: {
            for (final bill in bills ?? const <BillEntity>[])
              if (committedIds.contains(bill.id)) bill.id: bill,
          },
          unlinkedOccurrences: occurrences,
          settleUps: inputs.overview?.upcoming ?? const [],
        ),
        dueToday: unlinkedBeforeLine(
          entity: entity,
          unlinkedOccurrences: occurrences,
        ),
      );
    } catch (error, stackTrace) {
      _logRecovered('Could not place the stops on the line', error, stackTrace);
      final end = entity.endDate.dateOnly;
      return (
        stops: [
          if (end.isAfter(entity.today.dateOnly))
            LineStop(day: end, kind: LineStopKind.end, title: ''),
        ],
        dueToday: const <LineStop>[],
      );
    }
  }

  /// The active budget's pace, or null when there is none to show or it
  /// cannot be read (not critical for the dashboard).
  Future<SpendingPace?> _spendingPace(SafeToSpendEntity? safeToSpend) async {
    final useCase = getSpendingPaceUseCase;
    if (useCase == null || safeToSpend == null) return null;
    try {
      return await useCase(safeToSpend);
    } catch (error, stackTrace) {
      _logRecovered('Could not read the spending pace', error, stackTrace);
      return null;
    }
  }

  /// Budget [id]; null when it cannot be read.
  Future<BudgetEntity?> _budgetById(String id) async {
    try {
      return await budgetRepository.getBudgetById(id);
    } catch (error, stackTrace) {
      _logRecovered('Could not read budget $id', error, stackTrace);
      return null;
    }
  }

  /// The active budget has not started or has ended: show the engine's
  /// result for it (no daily figure) next to the budgets running today.
  Future<void> _loadNotRunning(
    Emitter<DashboardState> emit, {
    required String activeId,
    required DateTime today,
    required bool Function() isCurrent,
  }) async {
    final result = await getSafeToSpendUseCase(
      budgetId: activeId,
      referenceDate: today,
    );
    if (!isCurrent()) return;

    switch (result) {
      case BudgetError(:final failure):
        final resolved = _resolveErrorState(failure);
        final shown = resolved is DashboardEmpty
            ? await _empty(today)
            : resolved;
        if (isCurrent()) emit(shown);
      case BudgetSuccess(:final data):
        final recentExpenses = await getRecentExpensesUseCase(
          budgetId: activeId,
          referenceDate: today,
        );
        final upcomingBills = await _upcomingBills(today);
        final hasBills = await _hasBills(upcomingBills);
        final perBudget = await _perBudgetLimits(today);
        final inputs = await _lineInputs();
        if (!isCurrent()) return;

        // An archived budget that ended: Home sets up a new one from it.
        final archived = inputs.budgets
            ?.where((b) => b.id == activeId && b.isArchived)
            .firstOrNull;
        if (archived != null) {
          final empty = await _empty(today, archived: archived);
          if (isCurrent()) emit(empty);
          return;
        }

        final notStarted = data.status == SafeToSpendStatus.notStarted;
        final next = notStarted ? null : _nextPeriod(data, activeId, inputs);
        // Ended: its last day (for the close into the month) and the bills
        // it set aside that were never marked paid.
        final end = data.endDate.dateOnly;
        final lastDay = notStarted
            ? null
            : (await _dayTargets(activeId, end))[end];
        if (!isCurrent()) return;
        emit(
          DashboardNotRunning(
            activeBudgetId: activeId,
            safeToSpend: data,
            recentExpenses: recentExpenses,
            upcomingBills: upcomingBills ?? const [],
            upcomingBillsUnavailable: upcomingBills == null,
            hasBills: hasBills,
            otherBudgetLimits: [
              for (final limit in perBudget?.budgetLimits ?? const [])
                if (limit.budgetId != activeId) limit,
            ],
            lineStops: notStarted
                ? _lineStops(data, activeId, inputs).stops
                : const [],
            nextPeriod: next?.plan,
            nextStops: next?.stops ?? const [],
            lastDay: lastDay,
            endedUnpaid: notStarted
                ? const []
                : _endedUnpaid(activeId, inputs, today),
          ),
        );
    }
  }

  /// The ended budget [activeId]'s bill occurrences in its period that it
  /// set aside and were never marked paid; empty when unreadable.
  List<CommitmentOccurrence> _endedUnpaid(
    String activeId,
    _LineInputs inputs,
    DateTime today,
  ) {
    final bills = inputs.bills;
    final budgets = inputs.budgets;
    if (bills == null || budgets == null) return const [];
    try {
      final budget = budgets.firstWhere((b) => b.id == activeId);
      return billOccurrenceEnumerator
          .forBudget(
            budget: budget,
            bills: bills,
            budgetsById: {for (final b in budgets) b.id: b},
            today: today,
          )
          .occurrences;
    } catch (error, stackTrace) {
      _logRecovered(
        'Could not read the ended budget’s bills',
        error,
        stackTrace,
      );
      return const [];
    }
  }

  /// No active budget, or an archived one: the budgets still running today
  /// and, for [archived], what a budget set up on Home starts from. Each
  /// read recovers on its own (empty).
  Future<DashboardEmpty> _empty(
    DateTime today, {
    BudgetEntity? archived,
  }) async {
    final reads = await Future.wait<Object?>([
      _perBudgetLimits(today),
      if (archived != null) _lineInputs(),
    ]);
    final perBudget = reads[0] as PerBudgetSpendingTargetSuccess?;
    final inputs = archived == null ? null : reads[1] as _LineInputs;
    final bills = inputs?.bills;
    final budgets = inputs?.budgets;
    final loans = inputs?.loans;
    return DashboardEmpty(
      today: today,
      currency: archived?.currency ?? appCurrency(),
      otherBudgetLimits: perBudget?.budgetLimits ?? const [],
      carry:
          archived == null || bills == null || budgets == null || loans == null
          ? null
          : HomeCarry(
              from: archived,
              bills: bills,
              budgets: budgets,
              loans: loans,
            ),
    );
  }

  /// The ended budget's next period and its line, or null when the bills or
  /// budgets could not be read or it could not be worked out.
  ({NextPeriodPlan plan, List<LineStop> stops})? _nextPeriod(
    SafeToSpendEntity ended,
    String activeId,
    _LineInputs inputs,
  ) {
    final bills = inputs.bills;
    final budgets = inputs.budgets;
    final loans = inputs.loans;
    if (bills == null || budgets == null || loans == null) return null;
    try {
      final budget = budgets.firstWhere((b) => b.id == activeId);
      final dates = NextPeriodDates.afterPeriod(
        budget.startDate,
        budget.endDate,
      );
      // As the Budget tab's start sheet does: bills linked to no budget
      // stay that way. They are drawn as not linked, never set aside, and
      // Start leaves them alone (CALCULATION_RULES: not linked is
      // disclosed, never deducted).
      final plan =
          NextPeriodPlanner(
            enumerator: billOccurrenceEnumerator,
            calculator: safeToSpendCalculator,
          ).plan(
            ended: budget,
            start: dates.start,
            end: dates.end,
            bills: [
              for (final b in bills)
                if (b.budgetId != null) b,
            ],
            budgets: budgets,
            loans: loans,
            today: ended.today,
          );
      final first = plan.firstDay;
      final linked = {for (final c in first.commitments) c.billId};
      final notLinked = unlinkedOccurrences(
        enumerator: billOccurrenceEnumerator,
        budget: plan.budget,
        bills: [
          for (final b in bills)
            if (b.budgetId == null) b,
        ],
        budgetsById: {
          for (final b in budgets) b.id: b,
          plan.budget.id: plan.budget,
        },
        today: first.today,
      );
      return (
        plan: plan,
        stops: buildLineStops(
          entity: first,
          billsById: {
            for (final bill in bills)
              if (linked.contains(bill.id)) bill.id: bill,
          },
          unlinkedOccurrences: notLinked,
          settleUps: inputs.overview?.upcoming ?? const [],
        ),
      );
    } catch (error, stackTrace) {
      _logRecovered('Could not plan the next period', error, stackTrace);
      return null;
    }
  }

  /// Unpaid bills that are overdue (longest overdue first), then the next few
  /// due from today. Overdue ones lead because they need attention most;
  /// leaving them out let Home say "No bills due soon" while today's amount
  /// still set one aside. Null when they cannot be read, so Home says so
  /// rather than "No bills due soon" (not critical for the dashboard).
  Future<List<BillEntity>?> _upcomingBills(DateTime today) async {
    try {
      final overdue = await billRepository.getOverdueBills(today: today);
      // Soonest first, straight from the due-date index.
      final upcoming = await billRepository.getUpcomingBills(from: today);
      return [...overdue, ...upcoming];
    } catch (error, stackTrace) {
      _logRecovered('Could not read bills', error, stackTrace);
      return null;
    }
  }

  /// Whether any bill exists, paid ones included, so Home links to the
  /// bills even when none is coming up. Only read when [upcoming] is empty;
  /// false when the bills cannot be read.
  Future<bool> _hasBills(List<BillEntity>? upcoming) async {
    if (upcoming == null) return false;
    if (upcoming.isNotEmpty) return true;
    try {
      return (await billRepository.getBills()).isNotEmpty;
    } catch (error, stackTrace) {
      _logRecovered('Could not read bills', error, stackTrace);
      return false;
    }
  }

  /// Every running budget's daily limit (each carrying its safe-to-spend
  /// entity), or null when unavailable (not critical for the dashboard).
  Future<PerBudgetSpendingTargetSuccess?> _perBudgetLimits(
    DateTime today,
  ) async {
    try {
      final result = await getSpendingTargetsUseCase.callPerBudget(
        referenceDate: today,
      );
      return result is PerBudgetSpendingTargetSuccess ? result : null;
    } catch (error, stackTrace) {
      _logRecovered('Could not work out daily limits', error, stackTrace);
      return null;
    }
  }

  /// Logs a failure the dashboard carries on without, so its cause is not
  /// lost.
  void _logRecovered(String what, Object error, StackTrace stackTrace) {
    developer.log(
      '[Dashboard] $what',
      name: 'Dashboard',
      error: error,
      stackTrace: stackTrace,
    );
  }

  DashboardState _resolveErrorState(BudgetFailure failure) {
    if (failure.type == BudgetErrorType.notFound) {
      return const DashboardEmpty();
    }
    return DashboardError(message: failure.message);
  }
}

/// The reads [DashboardBloc] builds the line's stops from; null when that
/// read failed.
class _LineInputs {
  final List<BillEntity>? bills;
  final List<BudgetEntity>? budgets;
  final PayLaterOverview? overview;
  final List<LoanLedger>? loans;

  const _LineInputs({
    required this.bills,
    required this.budgets,
    required this.overview,
    required this.loans,
  });
}
