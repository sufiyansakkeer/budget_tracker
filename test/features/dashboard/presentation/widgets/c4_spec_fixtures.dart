import 'package:monivo/features/budget/domain/entities/budget_status.dart';
import 'package:monivo/features/budget/domain/entities/budget_summary_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/domain/entities/recent_expense_entity.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';

import 'safe_to_spend_fixtures.dart';

/// The C4 spec scenarios (docs/design/c4-spec.md §4 and §8) at entity
/// level, for widget tests and goldens: budget "December" ₹30,000, 1–30 Dec
/// 2026, today Wed 9 Dec; Electricity ₹2,200 linked (due 15 Dec), Netflix
/// ₹649 not linked (21 Dec), ₹1,000 kept aside, a ₹2,000 savings goal, and
/// Ravi's canteen settling on 15 Dec. Every figure comes from the real
/// calculator.
enum C4Scenario { home, over, morning, billsUnavailable, busy }

final c4Today = DateTime(2026, 12, 9);
final c4Start = DateTime(2026, 12, 1);
final c4End = DateTime(2026, 12, 30);

/// The engine result for [scenario], in [currency] (the same figures).
SafeToSpendEntity c4Entity(C4Scenario scenario, {String currency = 'INR'}) {
  final (period, today) = switch (scenario) {
    C4Scenario.home || C4Scenario.billsUnavailable => (6000.0, 300.0),
    C4Scenario.over => (6700.0, 1000.0),
    C4Scenario.morning => (5700.0, 0.0),
    C4Scenario.busy => (6460.0, 760.0),
  };
  return safeToSpend(
    budgetId: 'december',
    name: 'December',
    currency: currency,
    amount: 30000,
    start: c4Start,
    end: c4End,
    today: c4Today,
    periodSpent: period,
    todaySpent: today,
    commitments: [
      bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
    ],
    billsUnavailable: scenario == C4Scenario.billsUnavailable,
    // The disclosure comes from the same bills read: none when it failed
    // (GetSafeToSpendUseCase passes `commitments?.unlinked ?? none`).
    unlinked: scenario == C4Scenario.billsUnavailable
        ? UnlinkedCommitmentSummary.none
        : const UnlinkedCommitmentSummary(count: 1, total: 649),
    reserved: 1000,
    savings: 2000,
  );
}

RecentExpenseEntity c4Expense(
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
List<TodayExpense> c4TodayExpenses(C4Scenario scenario) {
  final chai = TodayExpense(
    expense: c4Expense('chai', 'Chai and samosa', 60, 8, 40),
  );
  final auto = TodayExpense(
    expense: c4Expense(
      'auto',
      'Auto to office',
      120,
      9,
      15,
      category: 'Travel',
    ),
  );
  final lunch = TodayExpense(
    expense: c4Expense('lunch', 'Lunch', 120, 13, 10),
    tabName: "Ravi's canteen",
  );
  return switch (scenario) {
    C4Scenario.home || C4Scenario.billsUnavailable => [chai, auto, lunch],
    C4Scenario.over => [
      chai,
      auto,
      lunch,
      TodayExpense(expense: c4Expense('dinner', 'Dinner out', 700, 20, 30)),
    ],
    C4Scenario.morning => const [],
    // 12 expenses, ₹760: the newest two (Fruit, Bus home) and ten earlier
    // ones from 7:40 AM, ₹660 in all; the smallest is ₹30.
    C4Scenario.busy => [
      TodayExpense(expense: c4Expense('tea', 'Tea', 30, 7, 40)),
      chai,
      auto,
      TodayExpense(expense: c4Expense('print', 'Printout', 30, 10, 30)),
      TodayExpense(expense: c4Expense('water', 'Water', 40, 11, 45)),
      lunch,
      TodayExpense(expense: c4Expense('coffee', 'Coffee', 80, 14, 30)),
      TodayExpense(expense: c4Expense('snacks', 'Snacks', 50, 15, 40)),
      TodayExpense(expense: c4Expense('pens', 'Stationery', 60, 16, 50)),
      TodayExpense(expense: c4Expense('veg', 'Vegetables', 70, 18, 10)),
      TodayExpense(
        expense: c4Expense('bus', 'Bus home', 50, 19, 5, category: 'Travel'),
      ),
      TodayExpense(expense: c4Expense('fruit', 'Fruit', 50, 20, 20)),
    ],
  };
}

/// The stops after today: Electricity and Ravi's settle-up on 15 Dec,
/// Netflix on 21 Dec (not when bills could not load), the end on 30 Dec.
List<LineStop> c4Stops(C4Scenario scenario) => [
  if (scenario != C4Scenario.billsUnavailable)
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
  if (scenario != C4Scenario.billsUnavailable)
    LineStop(
      day: DateTime(2026, 12, 21),
      kind: LineStopKind.notLinked,
      title: 'Netflix',
      amount: 649,
      id: 'netflix',
    ),
  LineStop(day: c4End, kind: LineStopKind.end, title: ''),
];

/// Yesterday and today on the target series: Tue 8 closed ₹285.21 under a
/// ₹855.21 target (error: ₹380.86 under ₹950.86).
Map<DateTime, DayTarget> c4DayTargets(SafeToSpendEntity entity) {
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
SafeToSpendEntity c4Personal() => safeToSpend(
  budgetId: 'personal',
  name: 'Personal',
  amount: 6000,
  start: c4Start,
  end: c4End,
  today: c4Today,
  periodSpent: 1954.8,
);

BudgetSummaryEntity c4Summary(SafeToSpendEntity e) => BudgetSummaryEntity(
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
DashboardLoaded c4State(
  C4Scenario scenario, {
  SafeToSpendEntity? entity,
  List<LineStop>? stops,
  List<TodayExpense>? todayExpenses,
  bool withPersonal = true,
  List<LineStop> unlinkedToday = const [],
}) {
  final e = entity ?? c4Entity(scenario);
  return DashboardLoaded(
    budgetSummary: c4Summary(e),
    recentExpenses: const [],
    insights: const [],
    budgetDailyLimits: [limitFor(e), if (withPersonal) limitFor(c4Personal())],
    activeBudgetId: e.budgetId,
    todayExpenses: todayExpenses ?? c4TodayExpenses(scenario),
    dayTargets: c4DayTargets(e),
    lineStops: stops ?? c4Stops(scenario),
    unlinkedToday: unlinkedToday,
  );
}
