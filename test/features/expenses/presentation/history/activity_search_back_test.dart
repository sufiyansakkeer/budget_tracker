import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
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
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_bloc.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_event.dart';
import 'package:monivo/features/expenses/presentation/history/bloc/expense_history_state.dart';
import 'package:monivo/features/expenses/presentation/history/pages/expense_history_screen.dart';

import '../expense_test_fakes.dart';

ExpenseEntity _expense(String id, double amount, String note) {
  final at = DateTime(2026, 8, 5, 13);
  return ExpenseEntity(
    id: id,
    budgetId: 'personal',
    amount: amount,
    categoryId: 'food',
    note: note,
    date: DateTime(2026, 8, 5),
    time: at,
    createdAt: at,
    updatedAt: at,
  );
}

/// Back works in steps on Activity: the first closes the search (and its
/// query), the second leaves.
void main() {
  late MemoryExpenseRepository expenses;
  late StubBudgetRepository budgets;

  setUp(() {
    expenses = MemoryExpenseRepository();
    budgets = StubBudgetRepository([
      testBudget(start: DateTime(2026, 8, 1), end: DateTime(2026, 8, 31)),
    ]);
    for (final e in [_expense('a', 60, 'Chai'), _expense('b', 120, 'Lunch')]) {
      expenses.store[e.id] = e;
    }
  });

  Future<ExpenseHistoryBloc> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final history = ExpenseHistoryBloc(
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
    addTearDown(history.close);
    history.add(const ExpenseHistoryLoad());
    await history.stream.firstWhere(
      (s) => s.status == ExpenseHistoryStatus.loaded,
    );
    // Activity sits on a route under another, as a tab does over Today.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(body: Text('Today')),
      ),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<ExpenseHistoryBloc>.value(
          value: history,
          child: const ExpenseHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return history;
  }

  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.tap(find.byKey(const Key('searchButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, query);
    await tester.pump(ExpenseHistoryBloc.searchDebounce);
    await tester.pumpAndSettle();
  }

  testWidgets('the first Back closes the search and clears it; the second '
      'leaves Activity', (tester) async {
    final history = await pump(tester);
    await search(tester, 'chai');
    expect(find.text('Lunch'), findsNothing);

    await systemBack(tester);
    expect(find.byKey(const Key('activitySearch')), findsNothing);
    expect(history.state.query, isEmpty);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Chai'), findsOneWidget);

    await systemBack(tester);
    expect(find.byType(ExpenseHistoryScreen), findsNothing);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('the search\'s own back arrow does the same as the first Back', (
    tester,
  ) async {
    final history = await pump(tester);
    await search(tester, 'chai');

    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activitySearch')), findsNothing);
    expect(history.state.query, isEmpty);

    // Nothing is left on Back but leaving.
    await systemBack(tester);
    expect(find.byType(ExpenseHistoryScreen), findsNothing);
  });
}
