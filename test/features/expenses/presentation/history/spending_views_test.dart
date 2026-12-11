import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_motion.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/usecases/calculate_expense_summary_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_for_budgets_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/get_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/page_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/search_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/usecases/sort_expenses_usecase.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_event.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_state.dart';
import 'package:monivo/features/expenses/presentation/history/pages/expense_history_screen.dart';
import 'package:monivo/features/expenses/presentation/history/spending_view.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/day_marker.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/spending_parts.dart';
import 'package:monivo/features/reports/presentation/widgets/day_by_day_chart.dart';

import '../expense_test_fakes.dart';
import 'activity_fixture.dart';

/// Spending: the same expenses By day (the list, with "Day by day" folded
/// above it) or By category (ranked, each with its expenses under it).
void main() {
  late MemoryExpenseRepository expenses;

  setUp(() => expenses = MemoryExpenseRepository());

  Future<ExpenseHistoryBloc> pump(
    WidgetTester tester, {
    SpendingView view = SpendingView.byDay,
    bool reduceMotion = false,
  }) async {
    for (final e in ActivityFixture.expenses()) {
      expenses.store[e.id] = e;
    }
    tester.view.physicalSize = const Size(360, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final history = ExpenseHistoryBloc(
      dayTargets: (_) async => ActivityFixture.dayTargets(),
      activityExtras: (_) async => ActivityFixture.extras,
      getExpensesUseCase: GetExpensesUseCase(repository: expenses),
      getExpensesForBudgetsUseCase: GetExpensesForBudgetsUseCase(
        repository: expenses,
      ),
      getCategoriesUseCase: GetCategoriesUseCase(repository: expenses),
      searchExpensesUseCase: const SearchExpensesUseCase(),
      filterExpensesUseCase: const FilterExpensesUseCase(),
      sortExpensesUseCase: const SortExpensesUseCase(),
      calculateExpenseSummaryUseCase: const CalculateExpenseSummaryUseCase(),
      pageExpensesUseCase: const PageExpensesUseCase(pageSize: 40),
      budgetRepository: StubBudgetRepository([ActivityFixture.budget]),
    );
    addTearDown(history.close);
    history.add(const ExpenseHistoryLoad());
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: BlocProvider<ExpenseHistoryBloc>.value(
          value: history,
          child: ExpenseHistoryScreen(view: view),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return history;
  }

  Finder rank(String id) => find.byKey(Key('spendingCategory_$id'));
  double top(WidgetTester tester, Finder f) => tester.getTopLeft(f).dy;
  double fade(WidgetTester tester) => tester
      .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
      .opacity
      .value;

  testWidgets('titled Spending, By day first, with Day by day folded', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Spending'), findsOneWidget);
    final tabs = tester.widget<TabBar>(find.byKey(const Key('spendingTabs')));
    expect(tabs.controller!.index, SpendingView.byDay.index);
    expect(find.byType(DayByDay), findsNothing);
    expect(find.byType(DayMarker), findsWidgets);

    // Open: the chart and its table; closed again, not built.
    await tester.tap(find.byKey(const Key('dayByDayFold')));
    await tester.pumpAndSettle();
    expect(find.byType(DayByDay), findsOneWidget);
    await tester.tap(find.byKey(const Key('dayByDayFold')));
    await tester.pumpAndSettle();
    expect(find.byType(DayByDay), findsNothing);
  });

  test('the fold names the days that went over, leaving today out', () {
    final days = ActivityFixture.dayTargets(over: true).values;
    final today = days
        .map((d) => d.date)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final line = DayByDayFold.overDays(days, today);
    expect(line, startsWith('Over on '));
    expect(line, isNot(contains('9 Dec')));
    expect(DayByDayFold.overDays(const [], null), 'Not over on any day so far');
  });

  testWidgets('By category fades the list out over 80 ms, then ranks the '
      'categories in over 120 ms, each with its expenses', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('spendingTab_category')));
    await tester.pump();
    await tester.pump(AppMotion.navOut ~/ 2);
    expect(fade(tester), allOf(greaterThan(0), lessThan(1)));
    expect(rank('grocery'), findsNothing, reason: 'still on the way out');
    await tester.pump(AppMotion.navOut ~/ 2 + const Duration(milliseconds: 1));
    await tester.pump(AppMotion.navIn ~/ 2);
    expect(rank('grocery'), findsOneWidget);
    expect(fade(tester), lessThan(1), reason: 'on the way in');
    await tester.pumpAndSettle();
    expect(fade(tester), 1);

    // Largest first: Grocery ₹1,930, Food, Fuel, Travel, Shopping, Health.
    final order = ['grocery', 'food', 'fuel', 'travel', 'shopping', 'health'];
    for (var i = 1; i < order.length; i++) {
      expect(
        top(tester, rank(order[i - 1])),
        lessThan(top(tester, rank(order[i]))),
        reason: '${order[i - 1]} before ${order[i]}',
      );
    }
    // Grocery's five expenses sit under it, before Food.
    for (final id in ['veg8', 'weekly6', 'milk4', 'groceries3', 'monthly1']) {
      final row = find.byKey(Key('spendingCategoryExpense_$id'));
      expect(top(tester, row), greaterThan(top(tester, rank('grocery'))));
      expect(top(tester, row), lessThan(top(tester, rank('food'))));
    }
    expect(find.byType(DayMarker), findsNothing);
  });

  testWidgets("a category's row opens By day showing only it; By category "
      'again shows them all', (tester) async {
    final history = await pump(tester, view: SpendingView.byCategory);
    await tester.tap(rank('fuel'));
    await tester.pumpAndSettle();

    expect(history.state.filter.categoryId, 'fuel');
    final tabs = tester.widget<TabBar>(find.byKey(const Key('spendingTabs')));
    expect(tabs.controller!.index, SpendingView.byDay.index);
    expect(find.byType(DayMarker), findsWidgets);
    expect(find.bySemanticsLabel('Remove filter: Fuel'), findsOneWidget);
    expect(find.text('2 of 21 expenses, ₹1,100'), findsOneWidget);

    await tester.tap(find.byKey(const Key('spendingTab_category')));
    await tester.pumpAndSettle();
    expect(history.state.filter, const ExpenseHistoryFilter());
    expect(rank('grocery'), findsOneWidget);
  });

  testWidgets('search narrows By category to the categories it matches', (
    tester,
  ) async {
    final history = await pump(tester, view: SpendingView.byCategory);
    history.add(const ExpenseHistorySearchChanged('petrol'));
    // Past the search's debounce, on the test's clock.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(history.state.visibleExpenses, hasLength(2));

    expect(rank('fuel'), findsOneWidget);
    expect(rank('grocery'), findsNothing);
    expect(find.byKey(const Key('spendingCategoryExpense_petrol7')), findsOne);
    expect(find.byKey(const Key('spendingCategoryExpense_petrol3')), findsOne);
  });

  testWidgets('reduced motion: the view swaps at once', (tester) async {
    await pump(tester, reduceMotion: true);
    await tester.tap(find.byKey(const Key('spendingTab_category')));
    await tester.pump();
    await tester.pump();
    expect(rank('grocery'), findsOneWidget);
    expect(fade(tester), 1);
  });
}
