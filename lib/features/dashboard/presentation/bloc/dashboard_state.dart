import 'package:equatable/equatable.dart';

import '../../../../core/currency/day_result.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../budget/domain/entities/budget_summary_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../domain/entities/budget_daily_limit_entity.dart';
import '../../domain/entities/recent_expense_entity.dart';
import '../../domain/entities/repeat_purchase.dart';
import '../../domain/entities/smart_insight_entity.dart';
import '../../domain/entities/spending_pace.dart';
import '../../domain/entities/today_expense.dart';
import '../../domain/services/next_period_planner.dart';
import '../line/line_stop.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {
  const DashboardInitial();
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardLoaded extends DashboardState {
  final BudgetSummaryEntity budgetSummary;
  final List<RecentExpenseEntity> recentExpenses;
  final List<SmartInsight> insights;
  final List<BillEntity> upcomingBills;

  /// The bills could not be read, so [upcomingBills] is empty for that
  /// reason rather than because none are due.
  final bool upcomingBillsUnavailable;

  /// Any bill exists, paid ones included, so Home offers "See all".
  final bool hasBills;

  /// Per-budget daily spending limits — one entry per active budget.
  ///
  /// This is the primary data source for the "Today's Safe Spending"
  /// section. Each entry contains independent daily/weekly limits calculated
  /// using only that budget's data.
  final List<BudgetDailyLimitEntity> budgetDailyLimits;

  /// Id of the budget currently selected as active, so the UI can single out
  /// its entry in [budgetDailyLimits].
  final String? activeBudgetId;

  /// The active budget is archived (it can still be the active one, and its
  /// period can include today). Archived budgets get no daily figure, so the
  /// hero says so instead of reporting figures that failed to compute.
  final bool activeBudgetArchived;

  /// Day-by-day discretionary spending of the active budget against an even
  /// pace. Null when it could not be read or the budget is not running.
  final SpendingPace? spendingPace;

  /// Every expense of the active budget today, oldest first, each with the
  /// Pay later tab it was bought on. Empty when it could not be read.
  final List<TodayExpense> todayExpenses;

  /// The active budget's target per day, start to today (time of day
  /// zero), from `GetDayTargetsUseCase`. Empty when it could not be read
  /// or the budget is not running.
  final Map<DateTime, DayTarget> dayTargets;

  /// The stops after today on the active budget's line, end stop included
  /// (`buildLineStops`). Empty when the active budget has no figures.
  final List<LineStop> lineStops;

  /// Bills no budget sets aside that are due today: not on the line (it
  /// starts tomorrow), so Coming up lists them (`unlinkedDueToday`).
  final List<LineStop> unlinkedToday;

  /// What "Record again" offers: things bought on two or more of the 14
  /// days before today, worked out once per load (`RepeatPurchase.pick`).
  final List<RepeatPurchase> repeatPurchases;

  const DashboardLoaded({
    required this.budgetSummary,
    required this.recentExpenses,
    required this.insights,
    this.upcomingBills = const [],
    this.upcomingBillsUnavailable = false,
    this.hasBills = false,
    this.budgetDailyLimits = const [],
    this.activeBudgetId,
    this.activeBudgetArchived = false,
    this.spendingPace,
    this.todayExpenses = const [],
    this.dayTargets = const {},
    this.lineStops = const [],
    this.unlinkedToday = const [],
    this.repeatPurchases = const [],
  });

  /// The daily limit entry belonging to the active budget, if it is running
  /// today.
  BudgetDailyLimitEntity? get activeBudgetLimit {
    if (activeBudgetId == null) return null;
    for (final limit in budgetDailyLimits) {
      if (limit.budgetId == activeBudgetId) return limit;
    }
    return null;
  }

  /// Today's Safe Spending for the active budget (bills, money kept aside
  /// and the savings goal deducted) — the same entity its daily limit was
  /// derived from. Null when the active budget is not running today or the
  /// figures could not be computed.
  SafeToSpendEntity? get activeSafeToSpend => activeBudgetLimit?.safeToSpend;

  /// Daily limits for every other budget that is running today.
  List<BudgetDailyLimitEntity> get otherBudgetLimits => budgetDailyLimits
      .where((limit) => limit.budgetId != activeBudgetId)
      .toList();

  /// How today's amount moved since yesterday, from [dayTargets] with both
  /// targets floored for display by [DayResult.of] (design-spec §8):
  /// [delta] = today's shown target − yesterday's, and [yesterdayResult] =
  /// yesterday's shown target − what was spent yesterday (under when ≥ 0,
  /// over when < 0). Null on the period's first day, or when either day is
  /// missing.
  ({double delta, double yesterdayResult})? get changeSinceYesterday {
    final entity = activeSafeToSpend;
    if (entity == null) return null;
    final today = entity.today.dateOnly;
    if (!today.isAfter(entity.startDate.dateOnly)) return null;
    final now = dayTargets[today];
    final before = dayTargets[today.addDays(-1)];
    if (now == null || before == null) return null;

    final code = entity.currency;
    DayResult result(DayTarget day) =>
        DayResult.of(target: day.target, spent: day.spent, currency: code);
    final yesterday = result(before);
    return (
      delta: MoneyMath.forCurrency(
        code,
      ).subtract(result(now).shownTarget, yesterday.shownTarget),
      yesterdayResult: yesterday.difference,
    );
  }

  @override
  List<Object?> get props => [
    budgetSummary,
    recentExpenses,
    insights,
    upcomingBills,
    upcomingBillsUnavailable,
    hasBills,
    budgetDailyLimits,
    activeBudgetId,
    activeBudgetArchived,
    spendingPace,
    todayExpenses,
    dayTargets,
    lineStops,
    unlinkedToday,
    repeatPurchases,
  ];
}

/// The active budget exists but today is outside its period: it has not
/// started yet or has already ended. There is no daily figure; [safeToSpend]
/// carries the engine's not-started / ended result (bills set aside from it,
/// final balance) for the hero area.
class DashboardNotRunning extends DashboardState {
  final String activeBudgetId;
  final SafeToSpendEntity safeToSpend;
  final List<RecentExpenseEntity> recentExpenses;
  final List<BillEntity> upcomingBills;

  /// The bills could not be read (see [DashboardLoaded.upcomingBillsUnavailable]).
  final bool upcomingBillsUnavailable;

  /// Any bill exists (see [DashboardLoaded.hasBills]).
  final bool hasBills;

  /// Daily limits of the other budgets that are running today.
  final List<BudgetDailyLimitEntity> otherBudgetLimits;

  /// Not started: the stops on its line, from tomorrow to its end, as
  /// [DashboardLoaded.lineStops]. Empty when ended or unreadable.
  final List<LineStop> lineStops;

  /// Ended: the period after it, ready to start in one tap. Null when not
  /// ended, or when the bills or budgets could not be read.
  final NextPeriodPlan? nextPeriod;

  /// The stops on [nextPeriod]'s line, after its first day.
  final List<LineStop> nextStops;

  const DashboardNotRunning({
    required this.activeBudgetId,
    required this.safeToSpend,
    this.recentExpenses = const [],
    this.upcomingBills = const [],
    this.upcomingBillsUnavailable = false,
    this.hasBills = false,
    this.otherBudgetLimits = const [],
    this.lineStops = const [],
    this.nextPeriod,
    this.nextStops = const [],
  });

  @override
  List<Object?> get props => [
    activeBudgetId,
    safeToSpend,
    recentExpenses,
    upcomingBills,
    upcomingBillsUnavailable,
    hasBills,
    otherBudgetLimits,
    lineStops,
    nextPeriod,
    nextStops,
  ];
}

/// No budget is active: Home asks for one, next to what is still running.
class DashboardEmpty extends DashboardState {
  /// The day it was loaded; null means the screen reads the clock.
  final DateTime? today;

  /// The currency a budget created here starts in (the app's).
  final String currency;

  /// Budgets running today, none of them active.
  final List<BudgetDailyLimitEntity> otherBudgetLimits;

  /// Bill occurrences in [currency] over the next [looseDays] days that no
  /// budget sets aside, soonest first: what a new budget could set aside.
  final List<(DateTime, BillEntity)> looseBills;

  const DashboardEmpty({
    this.today,
    this.currency = 'INR',
    this.otherBudgetLimits = const [],
    this.looseBills = const [],
  });

  /// How far ahead [looseBills] looks: past the longest period offered.
  static const int looseDays = 62;

  @override
  List<Object?> get props => [today, currency, otherBudgetLimits, looseBills];
}

class DashboardError extends DashboardState {
  final String message;

  const DashboardError({required this.message});

  @override
  List<Object?> get props => [message];
}
