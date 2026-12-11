@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/pages/bills_list_screen.dart';
import 'package:monivo/features/budget/domain/entities/monthly_statistics_entity.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/budget/presentation/pages/budget_details_screen.dart';
import 'package:monivo/features/budget/presentation/pages/budget_list_screen.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';

import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_period_view.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_tab_title.dart';
import 'package:monivo/features/pay_later/presentation/pages/pay_later_overview_screen.dart';
import 'package:monivo/features/plan/presentation/pages/plan_screen.dart';
import 'package:monivo/features/plan/presentation/pages/tools_tab_screen.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';

import '../features/dashboard/presentation/widgets/home_spec_fixtures.dart';
import '../features/pay_later/presentation/pay_later_fixture.dart';
import '../features/plan/helpers/tools_tab_fakes.dart';
import '../helpers/bill_ui_fakes.dart';
import '../helpers/pay_later_fakes.dart';
import '../helpers/safe_to_spend_fakes.dart';
import 'golden_harness.dart';

class _StatsRepository extends ListBudgetRepository {
  _StatsRepository(super.budgets, super.activeId);

  @override
  Future<MonthlyStatisticsEntity> getBudgetStatistics(
    String budgetId, {
    DateTime? referenceDate,
  }) async => budgetId == 'personal'
      ? const MonthlyStatisticsEntity(
          totalSpent: 800,
          expenseCount: 2,
          todaySpending: 240,
        )
      : const MonthlyStatisticsEntity(
          totalSpent: 34897,
          expenseCount: 21,
          todaySpending: 570,
        );
}

BudgetEntity _budget(
  String id,
  String name, {
  required DateTime start,
  required DateTime end,
  double amount = 30000,
  double? remaining,
  String currency = 'INR',
  String? icon,
  String? color,
  bool archived = false,
}) => BudgetEntity(
  id: id,
  name: name,
  monthlyAmount: amount,
  remainingAmount: remaining ?? amount,
  currency: currency,
  startDate: start,
  endDate: end,
  icon: icon,
  color: color,
  isArchived: archived,
  createdAt: start,
  updatedAt: start,
);

void main() {
  // Budgets use a fixed day, so periods and day counts never change. USD
  // stands in for a second currency: the test engine has no Arabic font,
  // so OMR's symbol would draw as boxes.
  final fixedNow = DateTime(2026, 10, 9, 10);
  final household = _budget(
    'household',
    'October Household',
    start: DateTime(2026, 10, 1),
    end: DateTime(2026, 10, 31),
    amount: 60000,
    remaining: 25103,
    icon: 'family',
    color: '0xFF009688',
  );
  final budgets = [
    household,
    _budget(
      'personal',
      'Personal',
      start: DateTime(2026, 10, 8),
      end: DateTime(2026, 11, 7),
      amount: 4567,
      remaining: 3767,
      icon: 'personal',
      color: '0xFF9C27B0',
    ),
    _budget(
      'muscat',
      'Muscat trip',
      start: DateTime(2026, 10, 5),
      end: DateTime(2026, 10, 20),
      amount: 300,
      remaining: 120.5,
      currency: 'USD',
      icon: 'travel',
      color: '0xFF2196F3',
    ),
    _budget(
      'diwali',
      'Diwali',
      start: DateTime(2026, 11, 1),
      end: DateTime(2026, 11, 15),
      amount: 15000,
      icon: 'home',
      color: '0xFFFF9800',
    ),
    _budget(
      'summer',
      'Summer 2026',
      start: DateTime(2026, 6, 1),
      end: DateTime(2026, 8, 31),
      amount: 20000,
      remaining: -1200,
      icon: 'vacation',
      color: '0xFFF44336',
    ),
  ];

  setUp(() async {
    await getIt.reset();
    BudgetListScreen.clock = () => fixedNow;
    BudgetDetailsScreen.clock = () => fixedNow;
    final repository = _StatsRepository(budgets, 'household');
    getIt
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: repository,
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<BudgetRepository>(repository);
  });
  tearDown(() async {
    BudgetListScreen.clock = DateTime.now;
    BudgetDetailsScreen.clock = DateTime.now;
    await getIt.reset();
  });

  testWidgets('budgets list', (tester) async {
    await expectGoldenMatrix(
      tester,
      'budgets_list',
      const BudgetListScreen(),
      size: const Size(360, 1200),
    );
  }, skip: goldenSkip);

  testWidgets('budget details', (tester) async {
    // With the engine: the running page, not the no-figures one.
    getIt.registerSingleton<GetSafeToSpendUseCase>(
      fakeSafeToSpendUseCase(
        getIt<BudgetRepository>(),
        billRepository: SafeSpendFakeBillRepository(const []),
        clock: () => fixedNow,
      ),
    );
    await expectGoldenMatrix(
      tester,
      'budget_details',
      const BudgetDetailsScreen(budgetId: 'personal'),
      size: const Size(360, 900),
    );
  }, skip: goldenSkip);

  testWidgets('bills list', (tester) async {
    // The spec's world: December 1–30, today Wed 9 Dec 2026. The list
    // reads its own clock, so the image never depends on the real day.
    final today = DateTime(2026, 12, 9, 10);
    final previous = BillsListScreen.clock;
    BillsListScreen.clock = () => today;
    addTearDown(() => BillsListScreen.clock = previous);
    DateTime day(int d) => DateTime(2026, 12, d);
    BillEntity bill(
      String id,
      String title,
      double amount,
      DateTime due,
      BillCategory category, {
      String? budgetId,
      DateTime? paidOn,
      bool recurring = false,
    }) => BillEntity(
      id: id,
      title: title,
      amount: amount,
      currency: 'INR',
      category: category,
      dueDate: due,
      budgetId: budgetId,
      isPaid: paidOn != null,
      paidDate: paidOn,
      isRecurring: recurring,
      recurrenceType: recurring ? RecurrenceType.monthly : RecurrenceType.none,
      reminderEnabled: false,
      createdAt: day(1),
      updatedAt: day(1),
    );
    final december = _budget(
      'december',
      'December',
      start: day(1),
      end: day(30),
    );
    getIt
      ..unregister<ManageBudgetUseCase>()
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: _StatsRepository([december], 'december'),
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      );
    final bills = SafeSpendFakeBillRepository([
      bill('phone', 'Phone', 399, day(5), BillCategory.phone, recurring: true),
      bill(
        'power',
        'Electricity',
        1850,
        day(15),
        BillCategory.electricity,
        budgetId: 'december',
        recurring: true,
      ),
      bill(
        'netflix',
        'Netflix',
        649,
        day(18),
        BillCategory.subscription,
        recurring: true,
      ),
      bill(
        'water',
        'Water',
        350,
        day(20),
        BillCategory.water,
        budgetId: 'december',
        recurring: true,
      ),
      bill(
        'rent',
        'Rent',
        12000,
        DateTime(2027, 1, 1),
        BillCategory.rent,
        budgetId: 'december',
        recurring: true,
      ),
      bill(
        'internet',
        'Internet',
        999,
        day(3),
        BillCategory.internet,
        paidOn: day(3),
      ),
    ]);
    await expectGoldenMatrix(
      tester,
      'bills_list',
      BlocProvider<BillBloc>(
        create: (_) => buildTestBillBloc(bills),
        // As Plan embeds it: "New bill" at the top, no floating button.
        child: const BillsListScreen(embedded: true),
      ),
      size: const Size(360, 1100),
    );
  }, skip: goldenSkip);

  // Spec §3.5 with the spec's December figures.
  testWidgets('plan budget', (tester) async {
    final e = homeEntity(HomeScenario.home);
    BudgetEntity of(SafeToSpendEntity f) => _budget(
      f.budgetId,
      f.budgetName,
      start: f.startDate,
      end: f.endDate,
      amount: f.budgetAmount,
    );
    await expectGoldenMatrix(
      tester,
      'plan_budget',
      PlanScreen(
        bodyBuilder: (context, tab) => tab != PlanTab.budget
            ? const SizedBox.shrink()
            : Scaffold(
                body: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  children: [
                    BudgetPeriodView(
                      budget: of(e),
                      e: e,
                      expenseCount: 21,
                      others: [(of(homePersonal()), homePersonal())],
                      // The real title row; the menu stands in for the
                      // screen's overflow menu (one 48 dp icon button).
                      title: BudgetTabTitle(
                        name: e.budgetName,
                        figures: e,
                        onSwitch: () {},
                        actions: [
                          IconButton(
                            tooltip: 'More actions',
                            onPressed: () {},
                            icon: const Icon(Icons.more_vert_rounded),
                          ),
                        ],
                      ),
                      onShowWorking: () {},
                      onChangeTarget: () {},
                      onOpenBills: () {},
                      onOpenSpent: () {},
                      onAllBudgets: () {},
                      onOpenOther: (_) {},
                      onEdit: () {},
                      onStartNewPeriod: () {},
                    ),
                  ],
                ),
              ),
      ),
      size: const Size(360, 1700),
    );
  }, skip: goldenSkip);

  // The Tools tab: "Convert a price" (last used: US dollar), then the
  // widget, app lock, backup and export, none set up yet.
  testWidgets('plan tools', (tester) async {
    ToolsTabScreen.clock = () => toolsNoon;
    addTearDown(() => ToolsTabScreen.clock = DateTime.now);
    final converter = toolsConverterBloc();
    addTearDown(converter.close);
    final settings = toolsSettingsBloc();
    await expectGoldenMatrix(
      tester,
      'plan_tools',
      PlanScreen(
        initialTab: PlanTab.tools,
        bodyBuilder: (context, tab) => tab != PlanTab.tools
            ? const SizedBox.shrink()
            : toolsTab(converter: converter, settings: settings),
      ),
      size: const Size(360, 1300),
    );
  }, skip: goldenSkip);

  // Spec §3.6 with the spec's tabs.
  testWidgets('plan pay later', (tester) async {
    await expectGoldenMatrix(
      tester,
      'plan_pay_later',
      PlanScreen(
        initialTab: PlanTab.payLater,
        bodyBuilder: (context, tab) => tab != PlanTab.payLater
            ? const SizedBox.shrink()
            : BlocProvider(
                create: (_) => fixturePayLaterBloc(),
                child: const PayLaterOverviewScreen(embedded: true),
              ),
      ),
      size: const Size(360, 1700),
    );
  }, skip: goldenSkip);
}
