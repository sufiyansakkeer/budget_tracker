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
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/domain/entities/budget_daily_limit_entity.dart';
import 'package:monivo/features/dashboard/domain/entities/recent_expense_entity.dart';
import 'package:monivo/features/dashboard/domain/services/spending_pace_builder.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/day_close.dart';
import 'package:monivo/features/dashboard/presentation/line/home_ending.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_overview.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    // From 840 dp (an open foldable's 1,024 dp here): the list (400 dp) and
    // the details pane beside it, which holds Tomorrow and How it's worked
    // out (the spec's tablet Home). At 2× text, one column.
    await expectGoldenMatrix(
      tester,
      'home_tablet',
      _home(homeState(HomeScenario.home)),
      size: const Size(1024, 1300),
    );
  }, skip: goldenSkip);

  testWidgets('home tablet, landscape', (tester) async {
    // A landscape tablet: Home's 1,200 dp beside the rail of a 1,280 dp
    // window, 800 dp tall. The list fits; the pane's column stops at
    // 600 dp.
    await expectGoldenMatrix(
      tester,
      'home_tablet_landscape',
      _home(homeState(HomeScenario.home)),
      size: const Size(1200, 800),
    );
  }, skip: goldenSkip);

  testWidgets('home tablet, landscape, a row open', (tester) async {
    // Electricity tapped: its details in the pane, beside Tomorrow and the
    // working, the row marked in the list.
    await loadAppFonts();
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(1200, 800) * 2.0;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        goldenFrame(
          child: _home(homeState(HomeScenario.home)),
          brightness: brightness,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Electricity').first);
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          'goldens/home_tablet_detail.${brightness.name}.1x.png',
        ),
      );
    }
  }, skip: goldenSkip);

  testWidgets('home, the earlier sample budget', (tester) async {
    await expectGoldenMatrix(
      tester,
      'home_sample',
      _home(_sampleState()),
      size: const Size(360, 1400),
    );
  }, skip: goldenSkip);

  testWidgets('home with a pay later tab', (tester) async {
    // The spec: pay later lives in Coming up. Ravi's canteen owes ₹1,240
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

  // December's figures can't be worked out: the slot says so where the
  // figure goes; Spent today, its rows and Pay later still show.
  testWidgets('home without figures', (tester) async {
    final e = homeEntity(HomeScenario.home);
    final kirana = payLaterTab('kirana', name: 'Kirana', currency: 'INR');
    final overview = PayLaterOverview(
      totals: const [
        CurrencyTotals(
          currency: 'INR',
          owed: 2600,
          overdue: 0,
          addedThisMonth: 2600,
          paidThisMonth: 0,
        ),
      ],
      tabs: [
        TabLedger(
          tab: kirana,
          purchases: const [],
          payments: const [],
          periods: const [],
          owed: 2600,
          credit: 0,
          overdue: 0,
          nextSettleUp: null,
          totalAdded: 2600,
          totalPaid: 0,
          asOf: homeToday,
        ),
      ],
      activeTabCount: 1,
      upcoming: const [],
      recentPurchases: const [],
      recentPayments: const [],
      today: homeToday,
    );
    await expectGoldenMatrix(
      tester,
      'home_no_figures',
      _home(
        DashboardLoaded(
          budgetSummary: homeSummary(e),
          recentExpenses: const [],
          insights: const [],
          // Personal has its figures; December, the active one, hasn't.
          budgetDailyLimits: [limitFor(homePersonal())],
          activeBudgetId: e.budgetId,
          todayExpenses: homeTodayExpenses(HomeScenario.home),
          // The bloc's sum of the three: ₹60 + ₹120 + ₹120.
          spentToday: 300,
          activeBudget: BudgetEntity(
            id: e.budgetId,
            name: 'December',
            monthlyAmount: 30000,
            remainingAmount: 24000,
            currency: 'INR',
            startDate: homeStart,
            endDate: homeEnd,
            createdAt: homeStart,
            updatedAt: homeStart,
          ),
          today: homeToday,
        ),
        payLater: overview,
      ),
      size: const Size(360, 750),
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

  // The ending leads Home on payday (the spec): over, and folded into one
  // row once started or its days were opened.
  DashboardNotRunning endedNovember({double spent = 26360}) =>
      DashboardNotRunning(
        activeBudgetId: 'nov',
        safeToSpend: safeToSpend(
          budgetId: 'nov',
          name: 'November',
          today: DateTime(2026, 12, 1),
          start: DateTime(2026, 11, 1),
          end: DateTime(2026, 11, 30),
          amount: 28000,
          periodSpent: spent,
          savings: 2000,
        ),
      );

  testWidgets('home after its budget ran over', (tester) async {
    await expectGoldenMatrix(
      tester,
      'home_ended_over',
      _home(endedNovember(spent: 28640)),
      size: const Size(360, 900),
    );
  }, skip: goldenSkip);

  testWidgets('home after the ending folded', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    EndingStore.prefs = () => prefs;
    addTearDown(() => EndingStore.prefs = () => null);
    EndingStore.write(
      EndingRecord.of(
        endedNovember().safeToSpend,
      ).foldedOn(DateTime(2026, 12, 1)),
    );
    await expectGoldenMatrix(
      tester,
      'home_ended_folded',
      _home(endedNovember()),
      size: const Size(360, 900),
    );
  }, skip: goldenSkip);

  // The first look of a new day (the spec's "closed at midnight"), at rest:
  // yesterday's row, and the days since the last look after days away.
  testWidgets('home with yesterday closed', (tester) async {
    SharedPreferences.setMockInitialValues({
      DayCloseStore.key: '2026-12-09|2026-12-08',
    });
    final prefs = await SharedPreferences.getInstance();
    DayCloseStore.prefs = () => prefs;
    addTearDown(() => DayCloseStore.prefs = () => null);
    await expectGoldenMatrix(
      tester,
      'home_yesterday',
      _home(homeState(HomeScenario.morning)),
      size: const Size(360, 750),
    );
  }, skip: goldenSkip);

  testWidgets('home after days away', (tester) async {
    SharedPreferences.setMockInitialValues({
      DayCloseStore.key: '2026-12-09|2026-12-05',
    });
    final prefs = await SharedPreferences.getInstance();
    DayCloseStore.prefs = () => prefs;
    addTearDown(() => DayCloseStore.prefs = () => null);
    final e = homeEntity(HomeScenario.morning);
    DateTime d(int day) => DateTime(2026, 12, day);
    DayTarget t(int day, double target, double spent) => DayTarget(
      date: d(day),
      target: target,
      spent: spent,
      result: target - spent,
    );
    await expectGoldenMatrix(
      tester,
      'home_closed_days',
      _home(
        homeState(
          HomeScenario.morning,
          dayTargets: {
            d(5): t(5, 759.2307, 640),
            d(6): t(6, 764, 0),
            d(7): t(7, 795.8333, 0),
            d(8): t(8, 830.4347, 0),
            d(9): t(9, e.dailySafeToSpend, 0),
          },
        ),
      ),
      size: const Size(360, 900),
    );
  }, skip: goldenSkip);
}
