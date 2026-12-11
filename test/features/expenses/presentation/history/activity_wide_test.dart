import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/navigation/app_nav_rail.dart';
import 'package:monivo/core/router/app_page_transitions.dart';
import 'package:monivo/core/router/app_shell.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_window.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/activity_extra.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/usecases/calculate_expense_summary_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_for_budgets_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/page_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/search_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/sort_expenses_usecase.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_event.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_state.dart';
import 'package:monivo/features/expenses/presentation/history/pages/expense_history_screen.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/activity_header.dart';
import 'package:monivo/features/expenses/presentation/pages/expense_details_screen.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';

import '../../../../helpers/pay_later_fakes.dart';
import '../expense_test_fakes.dart';

/// Activity on a wide window (X-03, A-11; the spec's list and details):
/// the list beside the picked expense's details from 840 dp, one pane
/// beside the rail below that and at large text, and the phone unchanged.
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryExpenseRepository expenses;
  late StubBudgetRepository budgets;
  late GoRouter router;

  ExpenseEntity expense(String id, double amount, String note, int day) {
    final at = DateTime(2026, 8, day, 13);
    return ExpenseEntity(
      id: id,
      budgetId: 'personal',
      amount: amount,
      categoryId: 'food',
      note: note,
      date: DateTime(2026, 8, day),
      time: at,
      createdAt: at,
      updatedAt: at,
    );
  }

  setUp(() async {
    await getIt.reset();
    expenses = MemoryExpenseRepository();
    for (final e in [
      expense('a', 120, 'Lunch', 5),
      expense('b', 40, 'Tea', 4),
      expense('c', 300, 'Groceries', 3),
    ]) {
      expenses.store[e.id] = e;
    }
    budgets = StubBudgetRepository([
      testBudget(start: DateTime(2026, 8, 1), end: DateTime(2026, 8, 31)),
    ]);
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: budgets,
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
  });
  tearDown(() async {
    ExpenseUndo.blocFactory = () => getIt<ExpenseBloc>();
    await getIt.reset();
  });

  ExpenseHistoryBloc historyBloc() => ExpenseHistoryBloc(
    dayTargets: (_) async => const {},
    activityExtras: (_) async => ActivityExtras.empty,
    getExpensesUseCase: GetExpensesUseCase(repository: expenses),
    getExpensesForBudgetsUseCase: GetExpensesForBudgetsUseCase(
      repository: expenses,
    ),
    getCategoriesUseCase: GetCategoriesUseCase(repository: expenses),
    searchExpensesUseCase: const SearchExpensesUseCase(),
    filterExpensesUseCase: const FilterExpensesUseCase(),
    sortExpensesUseCase: const SortExpensesUseCase(),
    calculateExpenseSummaryUseCase: const CalculateExpenseSummaryUseCase(),
    pageExpensesUseCase: const PageExpensesUseCase(pageSize: 20),
    budgetRepository: budgets,
  );

  /// The app's shell around Activity; a row's own screen is a stand-in.
  Future<void> pumpApp(
    WidgetTester tester, {
    required Size size,
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
    final history = historyBloc();
    addTearDown(history.close);
    history.add(const ExpenseHistoryLoad());
    await tester.runAsync(
      () => history.stream.firstWhere(
        (s) => s.status == ExpenseHistoryStatus.loaded,
      ),
    );
    final rootKey = GlobalKey<NavigatorState>();
    router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: '/app/expenses',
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
                  builder: (_, _) => const Center(child: Text('home page')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/app/expenses',
                  builder: (_, _) => BlocProvider.value(
                    value: history,
                    child: ExpenseHistoryScreen(
                      createDetailsBloc: () =>
                          memoryExpenseBloc(expenses, budgets),
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: ':id',
                      parentNavigatorKey: rootKey,
                      builder: (_, state) => Scaffold(
                        body: Text('screen ${state.pathParameters['id']}'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            for (final path in ['/app/reports', '/app/plan'])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: path,
                    builder: (_, _) => Center(child: Text(path)),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> systemBack(WidgetTester tester) async {
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
      (_) {},
    );
    await settle(tester);
  }

  Finder inDetails(String text) => find.descendant(
    of: find.byType(ExpenseDetailsScreen),
    matching: find.text(text),
  );

  Finder picked(String id) => find.descendant(
    of: find.byKey(Key('dismiss_$id')),
    matching: find.byKey(const Key('expenseRowPicked')),
  );

  Finder row(String note) => find.descendant(
    of: find.byType(CustomScrollView),
    matching: find.text(note),
  );

  testWidgets('expanded: the list beside the newest expense, already picked', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1280, 800));

    expect(find.byType(AppNavRail), findsOneWidget);
    final header = tester.getRect(find.byType(ActivityHeader));
    expect(header.left, AppWindow.railWidth);
    expect(header.width, AppWindow.listPaneWidth);
    // The pane shows the newest expense, and its row says so.
    expect(inDetails('Lunch'), findsOneWidget);
    expect(picked('a'), findsOneWidget);
    expect(picked('b'), findsNothing);
    final semantics = tester.ensureSemantics();
    await tester.pump();
    final lunch = tester
        .getSemantics(find.bySemanticsLabel(RegExp(r'Lunch, Food, ')))
        .getSemanticsData();
    expect(lunch.hasFlag(SemanticsFlag.isSelected), isTrue);
    final tea = tester
        .getSemantics(find.bySemanticsLabel(RegExp(r'Tea, Food, ')))
        .getSemanticsData();
    expect(tea.hasFlag(SemanticsFlag.hasSelectedState), isTrue);
    expect(tea.hasFlag(SemanticsFlag.isSelected), isFalse);
    semantics.dispose();
    // The details' content stops at 480 dp and starts 32 dp in.
    final title = tester.getRect(inDetails('Expense'));
    expect(title.left, AppWindow.railWidth + 400 + 1 + 32);
    expect(
      tester.getRect(find.byKey(const Key('deleteExpenseButton'))).width,
      lessThanOrEqualTo(AppWindow.detailMaxWidth),
    );
  });

  testWidgets('expanded: a tapped row fills the pane; nothing is pushed', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1280, 800));

    await tester.tap(row('Tea'));
    await settle(tester);

    expect(inDetails('Tea'), findsOneWidget);
    expect(inDetails('Lunch'), findsNothing);
    expect(picked('b'), findsOneWidget);
    expect(picked('a'), findsNothing);
    expect(find.textContaining('screen '), findsNothing);
    // The list stays in view.
    expect(find.byType(ActivityHeader), findsOneWidget);
  });

  testWidgets('expanded: deleting in the pane picks the next expense', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1280, 800));

    await tester.tap(find.byKey(const Key('deleteExpenseButton')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
    await settle(tester);

    expect(expenses.store.containsKey('a'), isFalse);
    expect(inDetails('Tea'), findsOneWidget);
    expect(picked('b'), findsOneWidget);
    expect(find.text('Expense not found'), findsNothing);
  });

  for (final (name, size, scale) in [
    ('a tablet held upright', const Size(800, 1280), 1.0),
    ('a wide tablet at 200 % text', const Size(1280, 800), 2.0),
  ]) {
    testWidgets('$name: one pane; details replace the list, Back returns', (
      tester,
    ) async {
      await pumpApp(tester, size: size, textScale: scale);
      expect(find.byType(AppNavRail), findsOneWidget);
      expect(find.byType(ExpenseDetailsScreen), findsNothing);
      expect(picked('a'), findsNothing);

      await tester.tap(row('Tea'));
      await settle(tester);
      expect(inDetails('Tea'), findsOneWidget);
      expect(find.byType(ActivityHeader), findsNothing);
      expect(find.textContaining('screen '), findsNothing);

      // The pane's Back, then the system's: the list, then Today.
      await tester.tap(find.byKey(const Key('expensePaneBack')));
      await settle(tester);
      expect(find.byType(ExpenseDetailsScreen), findsNothing);
      expect(find.byType(ActivityHeader), findsOneWidget);

      await tester.tap(row('Tea'));
      await settle(tester);
      await systemBack(tester);
      expect(find.byType(ExpenseDetailsScreen), findsNothing);
      expect(find.byType(ActivityHeader), findsOneWidget);
      expect(find.text('home page'), findsNothing);

      await systemBack(tester);
      expect(find.text('home page'), findsOneWidget);
    });
  }

  testWidgets('turning the tablet sideways keeps the pick', (tester) async {
    await pumpApp(tester, size: const Size(800, 1280));
    await tester.tap(row('Tea'));
    await settle(tester);

    tester.view.physicalSize = const Size(1280, 800) * 2;
    await settle(tester);

    expect(find.byType(ActivityHeader), findsOneWidget);
    expect(inDetails('Tea'), findsOneWidget);
    expect(picked('b'), findsOneWidget);
    // No Back left over: the list is on screen.
    expect(find.byKey(const Key('expensePaneBack')), findsNothing);
    await systemBack(tester);
    expect(find.text('home page'), findsOneWidget);
  });

  testWidgets('a phone: a row opens its own screen, as before', (tester) async {
    await pumpApp(tester, size: const Size(360, 780));
    expect(find.byType(AppNavRail), findsNothing);
    expect(picked('a'), findsNothing);

    await tester.tap(row('Tea'));
    await settle(tester);

    expect(find.text('screen b'), findsOneWidget);
  });
}

/// Settles, letting the in-memory reads finish between frames.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
  await tester.pumpAndSettle();
}
