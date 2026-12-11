import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/core/constants/app_spacing.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/core/widgets/fade_slide_in.dart';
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
import 'package:monivo/features/expenses/presentation/history/widgets/day_marker.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_item.dart';

import '../../../../helpers/pay_later_fakes.dart';
import '../expense_test_fakes.dart';

ExpenseEntity _expense(
  String id,
  double amount, {
  String budgetId = 'personal',
  String categoryId = 'food',
  String? note,
  int day = 5,
}) {
  final at = DateTime(2026, 8, day, 13);
  return ExpenseEntity(
    id: id,
    budgetId: budgetId,
    amount: amount,
    categoryId: categoryId,
    note: note,
    date: DateTime(2026, 8, day),
    time: at,
    createdAt: at,
    updatedAt: at,
  );
}

void main() {
  late MemoryExpenseRepository expenses;
  late StubBudgetRepository budgets;

  setUp(() {
    expenses = MemoryExpenseRepository();
    budgets = StubBudgetRepository([
      testBudget(start: DateTime(2026, 8, 1), end: DateTime(2026, 8, 31)),
    ]);
  });

  void seed(List<ExpenseEntity> list) {
    for (final e in list) {
      expenses.store[e.id] = e;
    }
  }

  Map<DateTime, DayTarget> targets = const {};
  ActivityExtras extras = ActivityExtras.empty;

  ExpenseHistoryBloc bloc() => ExpenseHistoryBloc(
    dayTargets: (_) async => targets,
    activityExtras: (_) async => extras,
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

  Future<ExpenseHistoryBloc> pump(
    WidgetTester tester, {
    Size size = const Size(400, 800),
    double textScale = 1,
    Future<void> Function(ExpenseHistoryBloc bloc)? prepare,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final history = bloc();
    addTearDown(history.close);
    history.add(const ExpenseHistoryLoad());
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );
    if (prepare != null) await prepare(history);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: BlocProvider<ExpenseHistoryBloc>.value(
            value: history,
            child: const ExpenseHistoryScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return history;
  }

  testWidgets('amounts are in the active budget\'s currency (review: '
      'every amount showed ₹)', (tester) async {
    budgets.budgets['personal'] = testBudget(
      currency: 'OMR',
      start: DateTime(2026, 8, 1),
      end: DateTime(2026, 8, 31),
    );
    seed([_expense('a', 7.5, note: 'Lunch'), _expense('b', 2.25)]);
    await pump(tester);

    expect(find.text(AppMoney.format(7.5, currency: 'OMR')), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
  });

  testWidgets('a swiped expense that fails to delete comes back', (
    tester,
  ) async {
    seed([_expense('a', 120, note: 'Lunch')]);
    expenses.failWrites = 'database is locked';
    final history = bloc();
    addTearDown(history.close);
    final expenseBloc = memoryExpenseBloc(expenses, budgets);
    addTearDown(expenseBloc.close);
    history.add(const ExpenseHistoryLoad());
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ExpenseHistoryBloc>.value(value: history),
            BlocProvider<ExpenseBloc>.value(value: expenseBloc),
          ],
          child: const ExpenseHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('dismiss_a')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteExpenseConfirm')));
    await tester.pumpAndSettle();
    // The delete ran and failed.
    expect(
      find.text("Couldn't delete the expense. Try again."),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Lunch'), findsOneWidget);
    expect(expenses.store, contains('a'));
  });

  group('rows move in only for new data', () {
    bool animates(WidgetTester tester, String id) =>
        tester.widget<FadeSlideIn>(find.byKey(ValueKey('enter_$id'))).animate;

    testWidgets('rows a search brings into view show in place', (tester) async {
      seed([
        _expense('a', 390, note: 'Lunch'),
        _expense('b', 120, note: 'Taxi'),
      ]);
      await pump(tester, size: const Size(400, 1400));

      await tester.tap(find.byKey(const Key('searchButton')));
      await tester.pumpAndSettle();
      for (final query in ['Lunch', 'Taxi', '']) {
        await tester.enterText(find.byType(TextField).first, query);
        await tester.pump(ExpenseHistoryBloc.searchDebounce);
        await tester.pump();
        if (query != 'Lunch') expect(animates(tester, 'b'), isFalse);
        if (query != 'Taxi') expect(animates(tester, 'a'), isFalse);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('a new expense moves in', (tester) async {
      seed([_expense('a', 390, note: 'Lunch')]);
      final history = await pump(tester, size: const Size(400, 1400));

      seed([_expense('c', 80, note: 'Tea')]);
      history.add(const ExpenseHistoryRefresh());
      await tester.pump();
      await tester.pump();
      expect(animates(tester, 'c'), isTrue);
      expect(animates(tester, 'a'), isFalse);
      await tester.pumpAndSettle();
    });
  });

  testWidgets('a day header says what was spent and how many, quietly', (
    tester,
  ) async {
    seed([_expense('a', 120), _expense('b', 230, categoryId: 'fuel')]);
    await pump(tester);

    // Blueprint .dhe: the day's result only; the count is read out.
    expect(find.text('Spent ₹350'), findsOneWidget);
    expect(find.text('2 items'), findsNothing);
    // No summary over the plain stream; it totals a search or a filter.
    expect(find.text('Summary'), findsNothing);
  });

  testWidgets('the budget name in the lead opens the budget menu (spec)', (
    tester,
  ) async {
    seed([_expense('a', 120)]);
    await pump(tester);

    expect(find.byType(SegmentedButton<ExpenseViewMode>), findsNothing);
    expect(find.byKey(const Key('activityMenu')), findsNothing);
    await tester.tap(find.byKey(const Key('activityBudgetLink')));
    await tester.pumpAndSettle();
    // The budgets are the menu: one row each, then the other actions.
    expect(find.text('Active budget'), findsOneWidget);
    expect(find.byKey(const Key('budgetMenuRow_personal')), findsOneWidget);
    expect(find.text('Earlier periods and other dates'), findsOneWidget);
    expect(find.text('Manage budgets'), findsOneWidget);
    expect(find.byTooltip('About budgets and this list'), findsOneWidget);
    // One budget: nothing to view together.
    expect(find.text('View budgets together'), findsNothing);
    // Sort lives in "Sort and filter", not here.
    expect(find.text('Newest first'), findsOneWidget); // the status line
  });

  test(
    'sorted by amount, one list is ranked across every day (A-06)',
    () async {
      // 25 days, older days spending more: the largest come first, whatever
      // their day, and loading more adds the smaller ones below.
      seed([
        for (var day = 1; day <= 25; day++)
          _expense('e$day', 100.0 - day, day: day),
      ]);
      final history = bloc();
      addTearDown(history.close);
      history.add(const ExpenseHistoryLoad());
      await history.stream.firstWhere(
        (s) => s.status == ExpenseHistoryStatus.loaded,
      );

      history.add(
        const ExpenseHistorySortChanged(ExpenseSortOption.highestAmount),
      );
      final sorted = await history.stream.firstWhere(
        (s) => s.sort == ExpenseSortOption.highestAmount,
      );

      expect(sorted.loadedExpenses.map((e) => e.date.day), [
        for (var day = 1; day <= 20; day++) day,
      ]);
    },
  );

  test('oldest first puts the oldest day first (A-06)', () async {
    seed([for (var day = 1; day <= 3; day++) _expense('e$day', 10, day: day)]);
    final history = bloc();
    addTearDown(history.close);
    history.add(const ExpenseHistoryLoad());
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );
    history.add(const ExpenseHistorySortChanged(ExpenseSortOption.oldestFirst));
    final sorted = await history.stream.firstWhere(
      (s) => s.sort == ExpenseSortOption.oldestFirst,
    );
    expect(sorted.loadedExpenses.map((e) => e.date.day), [1, 2, 3]);
  });

  test(
    'clearing filters right after typing does not bring the search back',
    () async {
      final history = bloc();
      addTearDown(history.close);
      history.add(const ExpenseHistoryLoad());
      await history.stream.firstWhere(
        (s) => s.status == ExpenseHistoryStatus.loaded,
      );

      history.add(const ExpenseHistorySearchChanged('lunch'));
      history.add(const ExpenseHistoryClearFilters());
      // Past the search debounce.
      await Future<void>.delayed(const Duration(milliseconds: 500));

      expect(history.state.query, '');
    },
  );

  test('an active budget that cannot be read ends in the error state, '
      'not stuck loading', () async {
    budgets.failActiveReads = true;
    final history = bloc();
    addTearDown(history.close);

    history.add(const ExpenseHistoryLoad());
    final state = await history.stream
        .firstWhere((s) => s.status == ExpenseHistoryStatus.error)
        .timeout(const Duration(seconds: 5));

    expect(state.errorMessage, isNotNull);
  });

  test('with no active budget left, the header drops the old name', () async {
    final history = bloc();
    addTearDown(history.close);
    history.add(const ExpenseHistoryLoad());
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );
    expect(history.state.budgetName, 'Personal');

    budgets.activeId = null;
    history.add(const ExpenseHistoryRefresh());
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );

    expect(history.state.budgetName, isNull);
  });

  Future<void> openBudgetMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('activityBudgetLink')));
    await tester.pumpAndSettle();
  }

  /// A second budget running now, so the menu has one to switch to.
  void addHousehold() {
    final now = DateTime.now();
    budgets.budgets['household'] = testBudget(
      id: 'household',
      name: 'Household',
      start: now.subtract(const Duration(days: 5)),
      end: now.add(const Duration(days: 20)),
    );
  }

  testWidgets('budgets that cannot be read: the menu says so and offers '
      'Try again, and viewing together waits for them', (tester) async {
    seed([_expense('a', 120)]);
    final history = await pump(tester);
    budgets.failListing = true;

    await openBudgetMenu(tester);

    expect(
      find.text("Couldn't load your budgets. Nothing has changed."),
      findsOneWidget,
    );
    expect(find.text('Needs your budgets loaded'), findsOneWidget);
    await tester.tap(find.text('View budgets together'));
    await tester.pumpAndSettle();
    expect(find.text('View together'), findsNothing);

    budgets.failListing = false;
    await tester.tap(find.byKey(const Key('budgetMenuRetry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('budgetMenuRow_personal')), findsOneWidget);
    expect(history.state.isCombinedMode, isFalse);
  });

  testWidgets('ticking two budgets in the menu shows them together', (
    tester,
  ) async {
    addHousehold();
    seed([_expense('a', 120), _expense('b', 80, budgetId: 'household')]);
    final history = await pump(tester);

    await openBudgetMenu(tester);
    await tester.tap(find.text('View budgets together'));
    await tester.pumpAndSettle();
    // The active budget starts ticked; one more is needed.
    expect(find.text('Tick one more budget'), findsOneWidget);
    await tester.tap(find.byKey(const Key('budgetMenuCheck_household')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show 2 budgets together'));
    await tester.pumpAndSettle();

    expect(history.state.isCombinedMode, isTrue);
    expect(
      history.state.selectedBudgetIds,
      unorderedEquals(['personal', 'household']),
    );

    // Shown together: the pair is the chosen row, the singles follow.
    await tester.tap(find.byKey(const Key('viewModeToggle')));
    await tester.pumpAndSettle();
    expect(find.text('Shown on Spending'), findsOneWidget);
    expect(find.text('Personal and Household'), findsOneWidget);
    expect(find.text('Show one only. Today follows that one.'), findsOneWidget);
  });

  testWidgets('tapping a budget makes it active at once, with Undo', (
    tester,
  ) async {
    await getIt.reset();
    addTearDown(getIt.reset);
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: budgets,
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    addHousehold();
    seed([_expense('a', 120)]);
    await pump(tester);

    await openBudgetMenu(tester);
    await tester.tap(find.byKey(const Key('budgetMenuRow_household')));
    // The mark moves first; the sheet stays until it lands.
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Active budget'), findsOneWidget);
    // Not pumpAndSettle: that would run the Undo countdown out.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Active budget'), findsNothing);
    expect(budgets.activeId, 'household');
    expect(
      find.text(
        'Household is now active. Today follows it.',
        findRichText: true,
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('budgetSwitchedUndo')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(budgets.activeId, 'personal');
  });

  testWidgets('the header scrolls away with the list', (tester) async {
    seed([
      for (var i = 0; i < 30; i++) _expense('e$i', 10.0 + i, day: 1 + i % 20),
    ]);
    await pump(tester);
    expect(find.text('Spending').hitTestable(), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Spending').hitTestable(), findsNothing);
  });

  testWidgets('a combined view of two currencies totals each one '
      '(review: they were added together under ₹)', (tester) async {
    budgets.budgets['muscat'] = testBudget(
      id: 'muscat',
      name: 'Muscat',
      currency: 'OMR',
      start: DateTime(2026, 8, 1),
      end: DateTime(2026, 8, 31),
    );
    seed([
      _expense('a', 500),
      _expense('b', 300, day: 6),
      _expense('c', 4.5, budgetId: 'muscat'),
    ]);
    await pump(
      tester,
      prepare: (history) async {
        history.add(const ExpenseHistoryToggleViewMode());
        await history.stream.firstWhere((s) => s.allBudgets.length == 2);
        history.add(
          const ExpenseHistorySetBudgetSelection(['personal', 'muscat']),
        );
        history.add(const ExpenseHistoryApplyCombinedView());
        await history.stream.firstWhere(
          (s) =>
              s.status == ExpenseHistoryStatus.loaded &&
              s.summaryByCurrency.length == 2,
        );
      },
    );

    // One total per currency, never ₹804.50.
    expect(find.text('₹800'), findsOneWidget);
    expect(find.text(AppMoney.format(4.5, currency: 'OMR')), findsWidgets);
    expect(find.textContaining('804'), findsNothing);
    // 5 Aug mixes the two currencies, so it shows a count without a total;
    // 6 Aug is all rupees and keeps its total.
    expect(find.text('Spent ₹300'), findsOneWidget);
    expect(find.textContaining('Spent ₹500'), findsNothing);
    expect(find.text('Across 2 budgets · 3 expenses'), findsOneWidget);
  });

  testWidgets('UX-007: a combined INR + OMR view narrowed to OMR rows totals '
      'them in OMR, never under ₹', (tester) async {
    budgets.budgets['muscat'] = testBudget(
      id: 'muscat',
      name: 'Muscat',
      currency: 'OMR',
      start: DateTime(2026, 8, 1),
      end: DateTime(2026, 8, 31),
    );
    seed([
      _expense('a', 500),
      _expense('c', 4.5, budgetId: 'muscat', note: 'Karak tea'),
    ]);
    await pump(
      tester,
      prepare: (history) async {
        history.add(const ExpenseHistoryToggleViewMode());
        await history.stream.firstWhere((s) => s.allBudgets.length == 2);
        history.add(
          const ExpenseHistorySetBudgetSelection(['personal', 'muscat']),
        );
        history.add(const ExpenseHistoryApplyCombinedView());
        await history.stream.firstWhere(
          (s) =>
              s.status == ExpenseHistoryStatus.loaded &&
              s.summaryByCurrency.length == 2,
        );
      },
    );

    await tester.tap(find.byKey(const Key('searchButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'karak');
    await tester.pump(ExpenseHistoryBloc.searchDebounce);
    await tester.pumpAndSettle();

    final omr = AppMoney.format(4.5, currency: 'OMR');
    // The summary total and the day's total are both in OMR.
    expect(find.text(omr), findsWidgets);
    expect(find.text('Spent $omr'), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('fits at ${width.toInt()}dp with 200% text', (tester) async {
      seed([
        _expense('a', 123456.75, note: 'A long note about a big purchase'),
        _expense('b', 99, categoryId: 'entertainment'),
      ]);
      await pump(tester, size: Size(width, 800), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('on a tablet held upright the list is centred at the content '
      'width, like Home (UX-062)', (tester) async {
    seed([_expense('a', 120, note: 'Lunch'), _expense('b', 40, day: 4)]);
    // Medium (under 840 dp): one pane. Expanded widths put the list beside
    // the details (activity_wide_test.dart).
    await pump(tester, size: const Size(800, 1100));

    final header = tester.getRect(find.byType(ActivityHeader));
    expect(header.width, lessThanOrEqualTo(AppSizes.contentMaxWidth));
    expect(header.center.dx, closeTo(400, 1));
    // Spec §3.3: rows sit 60 dp in from the column's edge, past the
    // day line, and 20 dp short of its other edge.
    final row = tester.getRect(find.byType(ExpenseHistoryItem).first);
    expect(row.left, closeTo(header.left + 60, 1));
    expect(row.right, closeTo(header.right - 20, 1));
  });

  testWidgets('each day of the active budget shows its result (blueprint)', (
    tester,
  ) async {
    seed([_expense('a', 1200, day: 5)]);
    targets = {
      DateTime(2026, 8, 5): DayTarget(
        date: DateTime(2026, 8, 5),
        target: 1000,
        spent: 1200,
        result: -200,
      ),
    };
    addTearDown(() => targets = const {});
    await pump(tester);

    // Spec §3.3: the last day of the targets is today, so it keeps
    // today's marker and says how far over.
    expect(find.text('₹1,200 of ₹1,000'), findsOneWidget);
    expect(find.text('₹200 over'), findsOneWidget);
    expect(
      tester.widget<DayMarker>(find.byType(DayMarker)).kind,
      DayMarkerKind.today,
    );
  });

  group('tab payments and budget dates in the stream (blueprint)', () {
    final payment = TabPaymentExtra(
      id: 'p1',
      tabId: 't1',
      tabName: 'Cafeteria',
      amount: 600,
      currency: 'INR',
      at: DateTime(2026, 8, 7, 19),
    );
    final started = BudgetMarkerExtra(
      budgetId: 'personal',
      name: 'Personal',
      amount: 30000,
      currency: 'INR',
      started: true,
      days: 31,
      at: DateTime(2026, 8, 1),
    );

    setUp(() {
      extras = ActivityExtras(
        tabNameByExpense: const {'a': 'Cafeteria'},
        items: [payment, started],
      );
    });
    tearDown(() => extras = ActivityExtras.empty);

    testWidgets('a tab payment is not spending; a tab purchase names its '
        'tab; a budget start is a marker', (tester) async {
      seed([_expense('a', 390, note: 'Lunch'), _expense('b', 120, day: 6)]);
      await pump(tester, size: const Size(400, 1400));

      expect(find.text('Paid Cafeteria'), findsOneWidget);
      expect(find.text('not spending'), findsOneWidget);
      expect(find.text('Pay later, Cafeteria'), findsOneWidget);
      expect(find.text('Personal started'), findsOneWidget);
      expect(find.text('₹30,000 · 31 days'), findsOneWidget);
      // A payment isn't spending: the day totals count the expenses only.
      expect(find.text('Spent ₹510'), findsNothing);
    });

    testWidgets('Pay later shows tab purchases and payments only', (
      tester,
    ) async {
      seed([
        _expense('a', 390, note: 'Lunch'),
        _expense('b', 120, note: 'Taxi'),
      ]);
      await pump(tester, size: const Size(400, 1400));

      // Pay later is in Sort and filter's Show.
      await tester.tap(find.byKey(const Key('sortFilterButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sheetKind_payLater')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('applyFilters')));
      await tester.pumpAndSettle();

      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Taxi'), findsNothing);
      expect(find.text('Paid Cafeteria'), findsOneWidget);
      expect(find.text('Personal started'), findsNothing);
    });

    testWidgets('a search shows expenses only', (tester) async {
      seed([_expense('a', 390, note: 'Lunch')]);
      await pump(tester, size: const Size(400, 1400));

      await tester.tap(find.byKey(const Key('searchButton')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Lunch');
      await tester.pump(ExpenseHistoryBloc.searchDebounce);
      await tester.pumpAndSettle();

      expect(find.text('Lunch'), findsWidgets);
      expect(find.text('Paid Cafeteria'), findsNothing);
      expect(find.text('Personal started'), findsNothing);
    });
  });
}
