@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/dashboard/domain/services/bill_occurrence_enumerator.dart';
import 'package:monivo/features/dashboard/domain/services/next_period_planner.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/budget/domain/entities/budget_status.dart';
import 'package:monivo/features/budget/domain/entities/budget_summary_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/domain/entities/budget_daily_limit_entity.dart';
import 'package:monivo/features/dashboard/domain/entities/recent_expense_entity.dart';
import 'package:monivo/features/dashboard/domain/services/spending_pace_builder.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/dashboard/presentation/widgets/dashboard_header.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_overview.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';

import '../features/dashboard/presentation/widgets/home_spec_fixtures.dart';
import '../features/dashboard/presentation/widgets/safe_to_spend_fixtures.dart';
import '../features/pay_later/presentation/fake_pay_later_summary_cubit.dart';
import '../helpers/pay_later_fixtures.dart';
import 'golden_harness.dart';

/// Holds one state; events are ignored.
class _StaticDashboardBloc extends Bloc<DashboardEvent, DashboardState>
    implements DashboardBloc {
  _StaticDashboardBloc(super.initialState) {
    on<DashboardEvent>((_, _) {});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The sample budget on the emulator: ₹60,000 for October, ₹34,897 spent
/// (₹570 today), an ₹1,850 electricity bill set aside, a ₹3,000 savings goal
/// and one bill not linked.
DashboardLoaded _sampleState() {
  final entity = safeToSpend(
    name: 'October Household',
    amount: 60000,
    start: DateTime(2026, 10, 1),
    end: DateTime(2026, 10, 31),
    today: DateTime(2026, 10, 8),
    periodSpent: 34897,
    todaySpent: 570,
    savings: 3000,
    commitments: [
      bill('electricity', 1850, DateTime(2026, 10, 12), title: 'Electricity'),
    ],
    unlinked: const UnlinkedCommitmentSummary(count: 1, total: 649),
  );
  final pace = SpendingPaceBuilder.build(
    safeToSpend: entity,
    dailyDiscretionary: {
      DateTime(2026, 10, 1): 3200,
      DateTime(2026, 10, 2): 1900,
      DateTime(2026, 10, 3): 2400,
      DateTime(2026, 10, 4): 15210,
      DateTime(2026, 10, 5): 2967,
      DateTime(2026, 10, 6): 3600,
      DateTime(2026, 10, 7): 5050,
      DateTime(2026, 10, 8): 570,
    },
  );
  final realToday = DateTime.now();
  BillEntity upcoming(
    String id,
    String title,
    double amount,
    int inDays, {
    String? budgetId,
    BillCategory category = BillCategory.electricity,
  }) => BillEntity(
    id: id,
    title: title,
    amount: amount,
    currency: 'INR',
    category: category,
    // Relative to the real day, so "Due in 4 days" is stable.
    dueDate: DateTime(realToday.year, realToday.month, realToday.day + inDays),
    createdAt: DateTime(2026, 10, 1),
    updatedAt: DateTime(2026, 10, 1),
    budgetId: budgetId,
  );
  RecentExpenseEntity expense(
    String id,
    String note,
    double amount,
    DateTime date, {
    String category = 'Food',
    String icon = 'restaurant',
    String color = '#FF6B6B',
  }) => RecentExpenseEntity(
    id: id,
    amount: amount,
    categoryId: category.toLowerCase(),
    categoryName: category,
    categoryIcon: icon,
    categoryColorHex: color,
    note: note,
    date: date,
    createdAt: date,
  );
  final other = limitFor(
    safeToSpend(
      budgetId: 'personal',
      name: 'Personal',
      amount: 9000,
      start: DateTime(2026, 10, 1),
      end: DateTime(2026, 10, 31),
      today: DateTime(2026, 10, 8),
      periodSpent: 1620,
      todaySpent: 800,
    ),
  );
  return DashboardLoaded(
    budgetSummary: BudgetSummaryEntity(
      monthlyAmount: 60000,
      remainingBudget: 25103,
      totalSpent: 34897,
      todaySpending: 570,
      remainingDays: 24,
      daysPassed: 8,
      dailySafeSpending: 1069,
      budgetUtilization: 34897 / 60000,
      spendingPercentage: 58,
      remainingPercentage: 42,
      averageDailySpending: 4362,
      expectedPeriodEndSpending: 135000,
      expectedSavings: 0,
      expectedOverspending: 75000,
      todayOverspending: 0,
      status: BudgetStatus.underBudget,
      currency: 'INR',
      startDate: DateTime(2026, 10, 1),
      endDate: DateTime(2026, 10, 31),
    ),
    recentExpenses: [
      expense('lunch', 'Lunch', 390, DateTime(2026, 10, 8, 12, 40)),
      expense('breakfast', 'Breakfast', 180, DateTime(2026, 10, 8, 8, 30)),
      expense(
        'gift',
        'Birthday gift for Ananya',
        2200,
        DateTime(2026, 10, 7, 19, 30),
        category: 'Shopping',
        icon: 'shopping_cart',
        color: '#FECA57',
      ),
    ],
    insights: const [],
    upcomingBills: [
      upcoming('electricity', 'Electricity', 1850, 4, budgetId: 'b1'),
      upcoming(
        'netflix',
        'Netflix',
        649,
        12,
        category: BillCategory.subscription,
      ),
    ],
    budgetDailyLimits: [
      _withUtilization(limitFor(entity), 34897 / 60000),
      other,
    ],
    activeBudgetId: 'b1',
    spendingPace: pace,
  );
}

/// [limit] with the domain's spent ÷ amount ratio, which the shared
/// fixture leaves at 0.
BudgetDailyLimitEntity _withUtilization(
  BudgetDailyLimitEntity limit,
  double utilization,
) => BudgetDailyLimitEntity(
  budgetId: limit.budgetId,
  budgetName: limit.budgetName,
  dailyLimit: limit.dailyLimit,
  spentToday: limit.spentToday,
  remainingToday: limit.remainingToday,
  exceededToday: limit.exceededToday,
  progress: limit.progress,
  isOverLimit: limit.isOverLimit,
  status: limit.status,
  budgetStatus: limit.budgetStatus,
  budgetUtilization: utilization,
  monthlyAmount: limit.monthlyAmount,
  totalSpent: limit.totalSpent,
  remainingBudget: limit.remainingBudget,
  remainingDays: limit.remainingDays,
  weeklyTarget: limit.weeklyTarget,
  weeklySpent: limit.weeklySpent,
  weeklyRemaining: limit.weeklyRemaining,
  weeklyExceeded: limit.weeklyExceeded,
  weeklyProgress: limit.weeklyProgress,
  weeklyStatus: limit.weeklyStatus,
  currency: limit.currency,
  startDate: limit.startDate,
  endDate: limit.endDate,
  safeToSpend: limit.safeToSpend,
);

Widget _home(DashboardState state, {PayLaterOverview? payLater}) {
  final bloc = _StaticDashboardBloc(state);
  addTearDown(bloc.close);
  final payLaterCubit = FakePayLaterSummaryCubit(payLater);
  addTearDown(payLaterCubit.close);
  return MultiBlocProvider(
    providers: [
      BlocProvider<DashboardBloc>.value(value: bloc),
      BlocProvider<PayLaterSummaryCubit>.value(value: payLaterCubit),
    ],
    child: const DashboardScreen(),
  );
}

void main() {
  // Home in each spec state (docs/design/design-spec.md §4), at the
  // mockup's first-screen height.
  for (final (name, scenario) in [
    ('home', HomeScenario.home),
    ('home_over', HomeScenario.over),
    ('home_morning', HomeScenario.morning),
    ('home_error', HomeScenario.billsUnavailable),
    ('home_busy', HomeScenario.busy),
  ]) {
    testWidgets(name, (tester) async {
      await expectGoldenMatrix(
        tester,
        name,
        _home(homeState(scenario)),
        size: const Size(360, 750),
      );
    }, skip: goldenSkip);
  }

  testWidgets('home tablet', (tester) async {
    // Two columns from 840 dp: today and its line on the left, the sum
    // beside it.
    await expectGoldenMatrix(
      tester,
      'home_tablet',
      _home(homeState(HomeScenario.home)),
      size: const Size(1024, 1300),
    );
  }, skip: goldenSkip);

  testWidgets('home, the earlier sample budget', (tester) async {
    DashboardHeader.clock = () => DateTime(2026, 10, 8, 15, 30);
    addTearDown(() => DashboardHeader.clock = DateTime.now);
    await expectGoldenMatrix(
      tester,
      'home_sample',
      _home(_sampleState()),
      size: const Size(360, 1400),
    );
  }, skip: goldenSkip);

  testWidgets('home with a pay later tab', (tester) async {
    // Option A: pay later lives in Coming up. Ravi's canteen owes ₹1,240
    // and settles up on 15 Dec (a stop on the line); Kirana owes ₹300 with
    // no settle-up day, so its row closes the list. No separate section.
    final ravi = payLaterTab(
      'ravi',
      name: "Ravi's canteen",
      currency: 'INR',
      rhythm: const MonthlyDay(day: 15),
    );
    final settleUp = DateTime(2026, 12, 15);
    final overview = PayLaterOverview(
      totals: const [
        CurrencyTotals(
          currency: 'INR',
          owed: 1540,
          overdue: 0,
          addedThisMonth: 1540,
          paidThisMonth: 0,
        ),
      ],
      tabs: [
        TabLedger(
          tab: ravi,
          purchases: const [],
          payments: const [],
          periods: const [],
          owed: 1240,
          credit: 0,
          overdue: 0,
          nextSettleUp: settleUp,
          totalAdded: 1240,
          totalPaid: 0,
          asOf: homeToday,
        ),
        TabLedger(
          tab: payLaterTab('kirana', name: 'Kirana', currency: 'INR'),
          purchases: const [],
          payments: const [],
          periods: const [],
          owed: 300,
          credit: 0,
          overdue: 0,
          nextSettleUp: null,
          totalAdded: 300,
          totalPaid: 0,
          asOf: homeToday,
        ),
      ],
      activeTabCount: 2,
      upcoming: [(ravi, settleUp)],
      recentPurchases: const [],
      recentPayments: const [],
      today: homeToday,
    );
    await expectGoldenMatrix(
      tester,
      'home_pay_later',
      _home(homeState(HomeScenario.home), payLater: overview),
      size: const Size(360, 1100),
    );
  }, skip: goldenSkip);

  testWidgets('home without a budget', (tester) async {
    await expectGoldenMatrix(
      tester,
      'home_empty',
      _home(DashboardEmpty(today: DateTime(2026, 12, 9))),
      size: const Size(360, 900),
    );
  }, skip: goldenSkip);

  // The active budget, November (₹28,000), is archived: Home sets up a new
  // one from it, its two unpaid bills moved over. (28,000 − 2,200) ÷ 23 =
  // ₹1,121.73.
  testWidgets('home set up from an archived budget', (tester) async {
    final november = BudgetEntity(
      id: 'nov',
      name: 'November',
      monthlyAmount: 28000,
      remainingAmount: 28000,
      currency: 'INR',
      startDate: DateTime(2026, 11, 1),
      endDate: DateTime(2026, 11, 30),
      createdAt: DateTime(2026, 11, 1),
      updatedAt: DateTime(2026, 11, 1),
      isArchived: true,
    );
    BillEntity due(String id, double amount, int day) => BillEntity(
      id: id,
      title: id[0].toUpperCase() + id.substring(1),
      amount: amount,
      currency: 'INR',
      category: BillCategory.utilities,
      dueDate: DateTime(2026, 12, day),
      isRecurring: true,
      recurrenceType: RecurrenceType.monthly,
      createdAt: DateTime(2026, 11, 1),
      updatedAt: DateTime(2026, 11, 1),
      budgetId: 'nov',
    );
    await expectGoldenMatrix(
      tester,
      'home_empty_archived',
      _home(
        DashboardEmpty(
          today: DateTime(2026, 12, 9),
          carry: HomeCarry(
            from: november,
            bills: [due('electricity', 1850, 15), due('water', 350, 20)],
            budgets: [november],
          ),
        ),
      ),
      size: const Size(360, 900),
    );
  }, skip: goldenSkip);

  // December (1 to 30 Dec) starts in 3 days; nothing else runs today.
  testWidgets('home before its budget starts', (tester) async {
    final e = safeToSpend(
      budgetId: 'dec',
      name: 'December',
      today: DateTime(2026, 11, 28),
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 30),
      amount: 30000,
      reserved: 1000,
      savings: 2000,
      commitments: [
        bill('broadband', 999, DateTime(2026, 12, 3), title: 'Broadband'),
        bill('electricity', 2000, DateTime(2026, 12, 15), title: 'Electricity'),
      ],
    );
    LineStop stop(int day, LineStopKind kind, String title, [double? amt]) =>
        LineStop(
          day: DateTime(2026, 12, day),
          kind: kind,
          title: title,
          amount: amt,
          id: title.toLowerCase(),
        );
    await expectGoldenMatrix(
      tester,
      'home_not_started',
      _home(
        DashboardNotRunning(
          activeBudgetId: 'dec',
          safeToSpend: e,
          lineStops: [
            stop(3, LineStopKind.bill, 'Broadband', 999),
            stop(15, LineStopKind.bill, 'Electricity', 2000),
            stop(21, LineStopKind.notLinked, 'Netflix', 649),
            stop(30, LineStopKind.end, ''),
          ],
        ),
      ),
      size: const Size(360, 1200),
    );
  }, skip: goldenSkip);

  // November ended yesterday with ₹3,640 left; December is ready. Netflix
  // is linked to no budget, so December leaves it alone: drawn as not
  // linked, never set aside (as the Budget tab's start sheet).
  testWidgets('home after its budget ended', (tester) async {
    final november = BudgetEntity(
      id: 'nov',
      name: 'November',
      monthlyAmount: 30000,
      remainingAmount: 30000,
      currency: 'INR',
      startDate: DateTime(2026, 11, 1),
      endDate: DateTime(2026, 11, 30),
      createdAt: DateTime(2026, 11, 1),
      updatedAt: DateTime(2026, 11, 1),
      reservedAmount: 1000,
      savingsTarget: 2000,
    );
    BillEntity due(String id, double amount, int day, {String? budget}) =>
        BillEntity(
          id: id,
          title: id[0].toUpperCase() + id.substring(1),
          amount: amount,
          currency: 'INR',
          category: BillCategory.utilities,
          dueDate: DateTime(2026, 12, day),
          isRecurring: true,
          recurrenceType: RecurrenceType.monthly,
          createdAt: DateTime(2026, 11, 1),
          updatedAt: DateTime(2026, 11, 1),
          budgetId: budget,
        );
    final plan =
        NextPeriodPlanner(
          enumerator: const BillOccurrenceEnumerator(),
          calculator: SafeToSpendCalculator(BudgetCalculationService()),
        ).plan(
          ended: november,
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
          bills: [
            due('broadband', 999, 3, budget: 'nov'),
            due('electricity', 2000, 15, budget: 'nov'),
          ],
          budgets: [november],
          today: DateTime(2026, 12, 1),
        );
    LineStop stop(int day, LineStopKind kind, String title) => LineStop(
      day: DateTime(2026, 12, day),
      kind: kind,
      title: title,
      id: title.toLowerCase(),
    );
    await expectGoldenMatrix(
      tester,
      'home_ended',
      _home(
        DashboardNotRunning(
          activeBudgetId: 'nov',
          safeToSpend: safeToSpend(
            budgetId: 'nov',
            name: 'November',
            today: DateTime(2026, 12, 1),
            start: DateTime(2026, 11, 1),
            end: DateTime(2026, 11, 30),
            amount: 30000,
            periodSpent: 26360,
            reserved: 1000,
            savings: 2000,
          ),
          nextPeriod: plan,
          nextStops: [
            stop(3, LineStopKind.bill, 'Broadband'),
            stop(15, LineStopKind.bill, 'Electricity'),
            stop(15, LineStopKind.tab, 'Ravi’s canteen'),
            stop(21, LineStopKind.notLinked, 'Netflix'),
            stop(31, LineStopKind.end, ''),
          ],
        ),
      ),
      size: const Size(360, 1200),
    );
  }, skip: goldenSkip);
}
