import 'package:monivo/features/budget/domain/entities/budget_status.dart';
import 'package:monivo/features/budget/domain/entities/budget_summary_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/domain/entities/recent_expense_entity.dart';
import 'package:monivo/features/dashboard/domain/entities/repeat_purchase.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';

import 'safe_to_spend_fixtures.dart';

/// The spec scenarios (docs/design/design-spec.md §4 and §8) at entity
/// level, for widget tests and goldens: budget "December" ₹30,000, 1–30 Dec
/// 2026, today Wed 9 Dec; Electricity ₹2,200 linked (due 15 Dec), Netflix
/// ₹649 not linked (21 Dec), ₹1,000 kept aside, a ₹2,000 savings goal, and
/// Ravi's canteen settling on 15 Dec. Every figure comes from the real
/// calculator.
enum HomeScenario { home, over, morning, billsUnavailable, busy }

final homeToday = DateTime(2026, 12, 9);
final homeStart = DateTime(2026, 12, 1);
final homeEnd = DateTime(2026, 12, 30);

/// The engine result for [scenario], in [currency] (the same figures).
SafeToSpendEntity homeEntity(HomeScenario scenario, {String currency = 'INR'}) {
  final (period, today) = switch (scenario) {
    HomeScenario.home || HomeScenario.billsUnavailable => (6000.0, 300.0),
    HomeScenario.over => (6700.0, 1000.0),
    HomeScenario.morning => (5700.0, 0.0),
    HomeScenario.busy => (6460.0, 760.0),
  };
  return safeToSpend(
    budgetId: 'december',
    name: 'December',
    currency: currency,
    amount: 30000,
    start: homeStart,
    end: homeEnd,
    today: homeToday,
    periodSpent: period,
    todaySpent: today,
    commitments: [
      bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
    ],
    billsUnavailable: scenario == HomeScenario.billsUnavailable,
    // The disclosure comes from the same bills read: none when it failed
    // (GetSafeToSpendUseCase passes `commitments?.unlinked ?? none`).
    unlinked: scenario == HomeScenario.billsUnavailable
        ? UnlinkedCommitmentSummary.none
        : const UnlinkedCommitmentSummary(count: 1, total: 649),
    reserved: 1000,
    savings: 2000,
  );
}

RecentExpenseEntity homeExpense(
  String id,
  String note,
  double amount,
  int hour,
  int minute, {
  String category = 'Food',
}) {
  final at = DateTime(2026, 12, 9, hour, minute);
  return RecentExpenseEntity(
    id: id,
    amount: amount,
    categoryId: category.toLowerCase(),
    categoryName: category,
    categoryIcon: 'restaurant',
    categoryColorHex: '#FF6B6B',
    note: note,
    date: at,
    createdAt: at,
  );
}

/// Today's expenses for [scenario], oldest first.
List<TodayExpense> homeTodayExpenses(HomeScenario scenario) {
  final chai = TodayExpense(
    expense: homeExpense('chai', 'Chai and samosa', 60, 8, 40),
  );
  final auto = TodayExpense(
    expense: homeExpense(
      'auto',
      'Auto to office',
      120,
      9,
      15,
      category: 'Travel',
    ),
  );
  final lunch = TodayExpense(
    expense: homeExpense('lunch', 'Lunch', 120, 13, 10),
    tabName: "Ravi's canteen",
  );
  return switch (scenario) {
    HomeScenario.home || HomeScenario.billsUnavailable => [chai, auto, lunch],
    HomeScenario.over => [
      chai,
      auto,
      lunch,
      TodayExpense(expense: homeExpense('dinner', 'Dinner out', 700, 20, 30)),
    ],
    HomeScenario.morning => const [],
    // 12 expenses, ₹760: the newest two (Fruit, Bus home) and ten earlier
    // ones from 7:40 AM, ₹660 in all; the smallest is ₹30.
    HomeScenario.busy => [
      TodayExpense(expense: homeExpense('tea', 'Tea', 30, 7, 40)),
      chai,
      auto,
      TodayExpense(expense: homeExpense('print', 'Printout', 30, 10, 30)),
      TodayExpense(expense: homeExpense('water', 'Water', 40, 11, 45)),
      lunch,
      TodayExpense(expense: homeExpense('coffee', 'Coffee', 80, 14, 30)),
      TodayExpense(expense: homeExpense('snacks', 'Snacks', 50, 15, 40)),
      TodayExpense(expense: homeExpense('pens', 'Stationery', 60, 16, 50)),
      TodayExpense(expense: homeExpense('veg', 'Vegetables', 70, 18, 10)),
      TodayExpense(
        expense: homeExpense('bus', 'Bus home', 50, 19, 5, category: 'Travel'),
      ),
      TodayExpense(expense: homeExpense('fruit', 'Fruit', 50, 20, 20)),
    ],
  };
}

/// The stops after today: Electricity and Ravi's settle-up on 15 Dec,
/// Netflix on 21 Dec (not when bills could not load), the end on 30 Dec.
List<LineStop> homeStops(HomeScenario scenario) => [
  if (scenario != HomeScenario.billsUnavailable)
    LineStop(
      day: DateTime(2026, 12, 15),
      kind: LineStopKind.bill,
      title: 'Electricity',
      amount: 2200,
      id: 'electricity',
    ),
  LineStop(
    day: DateTime(2026, 12, 15),
    kind: LineStopKind.tab,
    title: "Ravi's canteen",
    id: 'ravi',
  ),
  if (scenario != HomeScenario.billsUnavailable)
    LineStop(
      day: DateTime(2026, 12, 21),
      kind: LineStopKind.notLinked,
      title: 'Netflix',
      amount: 649,
      id: 'netflix',
    ),
  LineStop(day: homeEnd, kind: LineStopKind.end, title: ''),
];

/// Yesterday and today on the target series: Tue 8 closed ₹285.21 under a
/// ₹855.21 target (error: ₹380.86 under ₹950.86).
Map<DateTime, DayTarget> homeDayTargets(SafeToSpendEntity entity) {
  final error = !entity.commitmentsAvailable;
  final yesterday = error ? 950.8636 : 855.2105;
  return {
    DateTime(2026, 12, 8): DayTarget(
      date: DateTime(2026, 12, 8),
      target: yesterday,
      spent: 570,
      result: yesterday - 570,
    ),
    DateTime(2026, 12, 9): DayTarget(
      date: DateTime(2026, 12, 9),
      target: entity.dailySafeToSpend,
      spent: entity.todayDiscretionary,
      result: entity.dailySafeToSpend - entity.todayDiscretionary,
    ),
  };
}

/// "Personal", the other budget running today: ₹183.87 a day.
SafeToSpendEntity homePersonal() => safeToSpend(
  budgetId: 'personal',
  name: 'Personal',
  amount: 6000,
  start: homeStart,
  end: homeEnd,
  today: homeToday,
  periodSpent: 1954.8,
);

BudgetSummaryEntity homeSummary(SafeToSpendEntity e) => BudgetSummaryEntity(
  monthlyAmount: e.budgetAmount,
  remainingBudget: e.availableBalance,
  totalSpent: e.periodSpent,
  todaySpending: e.todaySpent,
  remainingDays: e.remainingDays,
  daysPassed: e.daysPassed,
  dailySafeSpending: e.dailySafeToSpend,
  budgetUtilization: e.periodSpent / e.budgetAmount,
  spendingPercentage: 0,
  remainingPercentage: 0,
  averageDailySpending: 0,
  expectedPeriodEndSpending: 0,
  expectedSavings: 0,
  expectedOverspending: 0,
  todayOverspending: 0,
  status: BudgetStatus.underBudget,
  currency: e.currency,
  startDate: e.startDate,
  endDate: e.endDate,
);

/// The Home state for [scenario], [entity] overriding the engine result
/// (used for edge cases such as the last day).
DashboardLoaded homeState(
  HomeScenario scenario, {
  SafeToSpendEntity? entity,
  List<LineStop>? stops,
  List<TodayExpense>? todayExpenses,
  bool withPersonal = true,
  List<LineStop> unlinkedToday = const [],
  List<RepeatPurchase> repeatPurchases = const [],
  Map<DateTime, DayTarget>? dayTargets,
}) {
  final e = entity ?? homeEntity(scenario);
  return DashboardLoaded(
    budgetSummary: homeSummary(e),
    recentExpenses: const [],
    insights: const [],
    budgetDailyLimits: [
      limitFor(e),
      if (withPersonal) limitFor(homePersonal()),
    ],
    activeBudgetId: e.budgetId,
    todayExpenses: todayExpenses ?? homeTodayExpenses(scenario),
    dayTargets: dayTargets ?? homeDayTargets(e),
    lineStops: stops ?? homeStops(scenario),
    unlinkedToday: unlinkedToday,
    repeatPurchases: repeatPurchases,
  );
}
