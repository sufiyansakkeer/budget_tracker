@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/router/app_page_transitions.dart';
import 'package:monivo/core/router/app_shell.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/entities/bill_failure.dart';
import 'package:monivo/features/bills/domain/repository/bill_repository.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/pages/bill_details_screen.dart';
import 'package:monivo/features/bills/presentation/pages/bills_list_screen.dart';
import 'package:monivo/features/plan/presentation/pages/plan_screen.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_day_targets_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/usecases/calculate_expense_summary_usecase.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_event.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_state.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_event.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_state.dart';
import 'package:monivo/features/expenses/presentation/history/pages/expense_history_screen.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_group_header.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_purchase_usecase.dart';

import '../features/expenses/presentation/expense_test_fakes.dart';
import '../features/expenses/presentation/history/activity_fixture.dart';
import '../helpers/bill_payment_fakes.dart';
import '../helpers/bill_ui_fakes.dart';
import '../helpers/pay_later_fakes.dart';
import '../helpers/safe_to_spend_fakes.dart';
import 'golden_harness.dart';

/// Holds one state; events are ignored.
class _StaticHistoryBloc extends Bloc<ExpenseHistoryEvent, ExpenseHistoryState>
    implements ExpenseHistoryBloc {
  _StaticHistoryBloc(super.initialState) {
    on<ExpenseHistoryEvent>((_, _) {});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StaticExpenseBloc extends Bloc<ExpenseEvent, ExpenseState>
    implements ExpenseBloc {
  _StaticExpenseBloc(super.initialState) {
    on<ExpenseEvent>((_, _) {});
  }

  @override
  final TabPurchaseUseCase tabPurchases = FakeTabPurchaseUseCase();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DayTargets implements GetDayTargetsUseCase {
  @override
  Future<Map<DateTime, DayTarget>> call(
    String budgetId, {
    DateTime? referenceDate,
  }) async => ActivityFixture.dayTargets();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The spec's wide layout (X-03, A-11) through the app's shell: the
/// navigation rail with Activity beside it. Spec §8's December, today
/// Wed 9 Dec; on a wide tablet the newest expense, Lunch, is picked and
/// its details fill the pane. At 2× text the window has one pane.
void main() {
  setUp(() async {
    ExpenseGroupHeader.dateAfterToday = true;
    await getIt.reset();
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: StubBudgetRepository([ActivityFixture.budget]),
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    getIt.registerSingleton<GetDayTargetsUseCase>(_DayTargets());
  });
  tearDown(() async => getIt.reset());

  final all = ActivityFixture.expenses();
  ExpenseHistoryState history() => ExpenseHistoryState(
    status: ExpenseHistoryStatus.loaded,
    allExpenses: all,
    visibleExpenses: all,
    pageExpenses: all,
    loadedExpenses: all,
    categories: defaultCategories,
    summary: const CalculateExpenseSummaryUseCase()(all),
    budgetId: ActivityFixture.budget.id,
    budgetName: ActivityFixture.budget.name,
    budgetCurrency: 'INR',
    dayTargets: ActivityFixture.dayTargets(),
    extras: ActivityFixture.extras,
  );

  Widget app(
    Brightness brightness,
    double scale, {
    String initialLocation = '/app/expenses',
    WidgetBuilder? plan,
  }) {
    final rootKey = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute(
          pageBuilder: (context, state, navigationShell) =>
              AppPageTransitions.page(
                context: context,
                state: state,
                transition: AppTransition.fadeThrough,
                child: AppShell(
                  navigationShell: navigationShell,
                  onAdd: (_) {},
                ),
              ),
          navigatorContainerBuilder: (context, navigationShell, children) =>
              FadeThroughBranchContainer(
                currentIndex: navigationShell.currentIndex,
                children: children,
              ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/app/home',
                  builder: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/app/expenses',
                  builder: (_, _) => BlocProvider<ExpenseHistoryBloc>(
                    create: (_) => _StaticHistoryBloc(history()),
                    child: ExpenseHistoryScreen(
                      createDetailsBloc: () => _StaticExpenseBloc(
                        ExpenseState(
                          status: ExpenseBlocStatus.loaded,
                          expense: all.first,
                          categories: defaultCategories,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            for (final path in ['/app/reports', '/app/plan'])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: path,
                    builder: (context, _) => path == '/app/plan' && plan != null
                        ? plan(context)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: brightness == Brightness.light
          ? AppTheme.lightTheme
          : AppTheme.darkTheme,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: child!,
      ),
    );
  }

  Future<void> expectWide(
    WidgetTester tester,
    String name,
    Size size, {
    String initialLocation = '/app/expenses',
    WidgetBuilder? plan,
  }) async {
    await loadAppFonts();
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = size * 2.0;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        // A fresh tree each time: the router keeps its own state.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          app(
            brightness,
            scale,
            initialLocation: initialLocation,
            plan: plan,
          ),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/$name.${brightness.name}.${scale.toStringAsFixed(0)}x.png',
          ),
        );
      }
    }
  }

  // Expanded: rail, the list (400 dp) and Lunch's details beside it. At
  // 2× text, one pane beside the rail.
  testWidgets('expenses tablet', (tester) async {
    await expectWide(tester, 'expenses_tablet', const Size(1280, 800));
  }, skip: goldenSkip);

  // Medium: rail and the list in one pane, centred at the content width.
  testWidgets('expenses tablet portrait', (tester) async {
    await expectWide(
      tester,
      'expenses_tablet_portrait',
      const Size(800, 1280),
    );
  }, skip: goldenSkip);

  // A phone turned sideways: the short rail gives back the dock's height.
  testWidgets('nav rail landscape phone', (tester) async {
    await expectWide(tester, 'nav_rail_landscape', const Size(780, 360));
  }, skip: goldenSkip);

  // Plan → Bills, expanded: the list (400 dp) with the overdue Phone
  // picked and its details beside it. At 2× text, one pane, nothing
  // picked. Spec world: today Wed 9 Dec 2026, December 1–30 Dec.
  testWidgets('bills tablet', (tester) async {
    final now = DateTime(2026, 12, 9, 10);
    DateTime day(int d) => DateTime(2026, 12, d);
    final december = BudgetEntity(
      id: 'december',
      name: 'December',
      monthlyAmount: 30000,
      remainingAmount: 24000,
      currency: 'INR',
      startDate: day(1),
      endDate: day(30),
      createdAt: day(1),
      updatedAt: day(1),
    );
    BillEntity bill(
      String id,
      String title,
      double amount,
      DateTime due, {
      String? budgetId,
      DateTime? paidOn,
    }) => BillEntity(
      id: id,
      title: title,
      amount: amount,
      currency: 'INR',
      category: BillCategory.other,
      dueDate: due,
      budgetId: budgetId,
      isPaid: paidOn != null,
      paidDate: paidOn,
      isRecurring: true,
      recurrenceType: RecurrenceType.monthly,
      reminderEnabled: false,
      createdAt: day(1),
      updatedAt: day(1),
    );
    final bills = SafeSpendFakeBillRepository([
      bill('phone', 'Phone', 399, day(5)),
      bill('power', 'Electricity', 1850, day(15), budgetId: 'december'),
      bill('netflix', 'Netflix', 649, day(18)),
      bill('water', 'Water', 350, day(20), budgetId: 'december'),
      bill('rent', 'Rent', 12000, DateTime(2027, 1, 1), budgetId: 'december'),
      bill('internet', 'Internet', 999, day(19), paidOn: day(3)),
    ]);
    await getIt.unregister<ManageBudgetUseCase>();
    getIt
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: ListBudgetRepository([december], 'december'),
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<BillRepository>(bills)
      ..registerSingleton<PayBillUseCase>(
        FakePayBillUseCase(
          const BillError(
            BillFailure(type: BillErrorType.invalidInput, message: 'unused'),
          ),
        ),
      );
    final listClock = BillsListScreen.clock;
    final detailsClock = BillDetailsScreen.clock;
    BillsListScreen.clock = () => now;
    BillDetailsScreen.clock = () => now;
    addTearDown(() {
      BillsListScreen.clock = listClock;
      BillDetailsScreen.clock = detailsClock;
    });

    await expectWide(
      tester,
      'bills_tablet',
      const Size(1280, 800),
      initialLocation: '/app/plan',
      plan: (_) => PlanScreen(
        initialTab: PlanTab.bills,
        bodyBuilder: (context, tab) => tab == PlanTab.bills
            ? BlocProvider<BillBloc>(
                create: (_) => buildTestBillBloc(bills),
                child: BillsListScreen(
                  embedded: true,
                  createDetailsBloc: () => buildTestBillBloc(bills),
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }, skip: goldenSkip);
}
