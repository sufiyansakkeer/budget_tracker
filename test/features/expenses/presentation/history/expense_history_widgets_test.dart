import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/budget_filter.dart';
import 'package:monivo/features/budget/domain/entities/monthly_statistics_entity.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_group.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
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
import 'package:monivo/features/expenses/presentation/history/widgets/expense_group_header.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_empty_state.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_error_widget.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_item.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_search_bar.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/sort_bottom_sheet.dart';

ExpenseEntity expense({
  required String id,
  double amount = 100,
  String categoryId = 'food',
  String? note,
  DateTime? date,
  String? receiptPath,
}) {
  final now = date ?? DateTime(2026, 8, 5);
  return ExpenseEntity(
    id: id,
    budgetId: 'budget-1',
    amount: amount,
    categoryId: categoryId,
    note: note,
    date: now,
    time: now,
    receiptImagePath: receiptPath,
    createdAt: now,
    updatedAt: now,
  );
}

class FakeHistoryRepository implements ExpenseRepository {
  final List<ExpenseEntity> expenses;
  FakeHistoryRepository(this.expenses);

  @override
  Future<void> createExpense(ExpenseEntity expense) async {}
  @override
  Future<void> updateExpense(ExpenseEntity expense) async {}
  @override
  Future<void> deleteExpense(String id) async {}
  @override
  Future<ExpenseEntity?> getExpenseById(String id) async => null;
  @override
  Future<List<ExpenseEntity>> getExpenses({
    String? budgetId,
    DateTime? from,
    DateTime? to,
  }) async => expenses;
  @override
  Future<List<ExpenseCategory>> getCategories() async => defaultCategories;
  @override
  Future<List<ExpenseEntity>> getExpensesForBudgets({
    required List<String> budgetIds,
  }) async => expenses.where((e) => budgetIds.contains(e.budgetId)).toList();

  @override
  Future<List<ExpenseEntity>> getExpensesForBill(String billId) async =>
      expenses.where((e) => e.billId == billId).toList();
}

class FakeBudgetRepository implements BudgetRepository {
  @override
  Future<T> transaction<T>(Future<T> Function() action) => action();

  final BudgetEntity? budget;
  FakeBudgetRepository({this.budget});

  @override
  Future<BudgetEntity?> getActiveBudget() async => budget;
  @override
  Future<String?> getActiveBudgetId() async => budget?.id;
  @override
  Future<void> setActiveBudgetId(String budgetId) async {}
  @override
  Future<BudgetEntity?> getBudgetById(String id) async => budget;
  @override
  Future<List<BudgetEntity>> getAllBudgets({
    BudgetQueryOptions? options,
  }) async => budget == null ? [] : [budget!];
  @override
  Future<BudgetEntity> createBudget(BudgetEntity budget) async => budget;
  @override
  Future<BudgetEntity> updateBudget(BudgetEntity budget) async => budget;
  @override
  Future<void> deleteBudget(String id) async {}
  @override
  Future<BudgetEntity> setBudgetArchived(
    String id, {
    required bool archived,
  }) async => budget ?? (throw StateError('No budget'));
  @override
  Future<BudgetEntity> duplicateBudget(
    String id, {
    required String newName,
    DateTime? startDate,
    DateTime? endDate,
  }) async => budget ?? (throw StateError('No budget'));
  @override
  Future<MonthlyStatisticsEntity> getBudgetStatistics(
    String budgetId, {
    DateTime? referenceDate,
  }) async => MonthlyStatisticsEntity.empty;
  @override
  Future<double> getTodaySpending(
    String budgetId, {
    DateTime? referenceDate,
  }) async => 0;
  @override
  Future<BudgetResult<BudgetCalculationContext>> getCalculationContext(
    String budgetId, {
    DateTime? referenceDate,
  }) async {
    if (budget == null || budgetId != budget!.id) {
      return BudgetError(
        BudgetFailure(
          type: BudgetErrorType.notFound,
          message: 'Budget not found',
        ),
      );
    }
    return BudgetSuccess(
      BudgetCalculationContext(
        budget: budget!,
        statistics: MonthlyStatisticsEntity.empty,
        referenceDate: referenceDate ?? DateTime.now(),
      ),
    );
  }

  @override
  Future<void> updateBudgetRemainingAmount(String budgetId) async {}

  @override
  Future<double> getExpensesTotalInRange(
    String budgetId, {
    required DateTime startDate,
    required DateTime endDate,
  }) async => 0.0;
}

ExpenseHistoryBloc buildBloc(ExpenseRepository repository) {
  return ExpenseHistoryBloc(
    getExpensesUseCase: GetExpensesUseCase(repository: repository),
    getExpensesForBudgetsUseCase: GetExpensesForBudgetsUseCase(
      repository: repository,
    ),
    getCategoriesUseCase: GetCategoriesUseCase(repository: repository),
    searchExpensesUseCase: const SearchExpensesUseCase(),
    filterExpensesUseCase: const FilterExpensesUseCase(),
    sortExpensesUseCase: const SortExpensesUseCase(),
    calculateExpenseSummaryUseCase: const CalculateExpenseSummaryUseCase(),
    pageExpensesUseCase: const PageExpensesUseCase(pageSize: 20),
    budgetRepository: FakeBudgetRepository(
      budget: BudgetEntity(
        id: 'budget-1',
        name: 'Personal',
        monthlyAmount: 30000,
        remainingAmount: 30000,
        currency: 'INR',
        startDate: DateTime(2026, 8, 1),
        endDate: DateTime(2026, 8, 31),
        createdAt: DateTime(2026, 8, 1),
        updatedAt: DateTime(2026, 8, 1),
      ),
    ),
  );
}

Widget wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: child),
  );
}

void main() {
  group('ExpenseHistoryItem', () {
    testWidgets('renders category, amount, note, and receipt indicator', (
      tester,
    ) async {
      final entity = expense(
        id: '1',
        amount: 250,
        note: 'Pizza',
        receiptPath: '/tmp/receipt.jpg',
      );
      await tester.pumpWidget(
        wrap(
          ExpenseHistoryItem(
            expense: entity,
            category: defaultCategories.first,
            onTap: () {},
          ),
        ),
      );

      // C4 row (spec §3.3 item 5): "Food, 12:00 AM" under the note.
      expect(find.textContaining('Food, '), findsOneWidget);
      expect(find.text('Pizza'), findsOneWidget);
      expect(find.byIcon(Icons.receipt_long_rounded), findsOneWidget);
      expect(find.text('₹250'), findsOneWidget);
    });
  });

  group('ExpenseGroupHeader', () {
    testWidgets('renders group label and item count', (tester) async {
      final group = ExpenseGroup(
        type: ExpenseGroupType.today,
        expenses: [
          expense(id: '1'),
          expense(id: '2'),
        ],
      );
      await tester.pumpWidget(wrap(ExpenseGroupHeader(group: group)));

      // Undated, so the plain label; the count is read out, not shown.
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('2 items'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('2 items')), findsOneWidget);
    });
  });

  group('ExpenseSearchBar', () {
    testWidgets('shows clear button when text present', (tester) async {
      final controller = TextEditingController(text: 'lunch');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        wrap(
          ExpenseSearchBar(
            controller: controller,
            onChanged: (_) {},
            onClear: () => controller.clear(),
          ),
        ),
      );

      expect(find.byKey(const Key('expenseSearchClear')), findsOneWidget);
    });
  });

  group('SortBottomSheet', () {
    testWidgets('shows all sort options', (tester) async {
      await tester.pumpWidget(
        wrap(SortBottomSheet(current: ExpenseSortOption.newestFirst)),
      );

      expect(find.text('Newest first'), findsOneWidget);
      expect(find.text('Oldest first'), findsOneWidget);
      expect(find.text('Highest amount'), findsOneWidget);
      expect(find.text('Lowest amount'), findsOneWidget);
      expect(find.text('Category'), findsOneWidget);
      expect(find.text('Alphabetical'), findsOneWidget);
    });
  });

  group('ExpenseHistoryEmptyState', () {
    testWidgets('shows add-first-expense action', (tester) async {
      await tester.pumpWidget(
        wrap(
          ExpenseHistoryEmptyState(
            hasAnyExpenses: false,
            hasSearchQuery: false,
            hasActiveFilters: false,
            onAddFirst: () {},
            onClearFilters: () {},
          ),
        ),
      );

      expect(find.text('No expenses yet'), findsOneWidget);
      expect(find.text('Add your first expense'), findsOneWidget);
    });

    testWidgets('shows clear filters action when filtered', (tester) async {
      await tester.pumpWidget(
        wrap(
          ExpenseHistoryEmptyState(
            hasAnyExpenses: true,
            hasSearchQuery: false,
            hasActiveFilters: true,
            onAddFirst: () {},
            onClearFilters: () {},
          ),
        ),
      );

      expect(find.text('Nothing matches these filters'), findsOneWidget);
      expect(find.text('Clear filters'), findsOneWidget);
    });
  });

  group('ExpenseHistoryErrorWidget', () {
    testWidgets('shows message and retry button', (tester) async {
      var retried = false;
      await tester.pumpWidget(
        wrap(
          ExpenseHistoryErrorWidget(
            message: 'DB failure',
            onRetry: () => retried = true,
          ),
        ),
      );

      expect(find.text('DB failure'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });
  });

  group('ExpenseHistoryScreen', () {
    testWidgets('renders empty state when no expenses', (tester) async {
      final bloc = buildBloc(FakeHistoryRepository(const []));
      addTearDown(bloc.close);
      // Pre-load so the widget renders the loaded state immediately.
      bloc.add(const ExpenseHistoryLoad());
      await bloc.stream.firstWhere(
        (s) => s.status == ExpenseHistoryStatus.loaded,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<ExpenseHistoryBloc>.value(
            value: bloc,
            child: const ExpenseHistoryScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('No expenses yet'), findsOneWidget);
    });

    testWidgets('renders list when expenses exist', (tester) async {
      final bloc = buildBloc(
        FakeHistoryRepository([
          expense(
            id: '1',
            amount: 100,
            note: 'Groceries',
            categoryId: 'grocery',
          ),
          expense(id: '2', amount: 200, note: 'Gas', categoryId: 'fuel'),
        ]),
      );
      addTearDown(bloc.close);
      bloc.add(const ExpenseHistoryLoad());
      await bloc.stream.firstWhere(
        (s) => s.status == ExpenseHistoryStatus.loaded,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<ExpenseHistoryBloc>.value(
            value: bloc,
            child: const ExpenseHistoryScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('Gas'), findsOneWidget);
      // Blueprint: search sits behind a header button; no summary over
      // the plain stream.
      expect(find.byKey(const Key('searchButton')), findsOneWidget);
      expect(find.byType(ExpenseSearchBar), findsNothing);
      expect(find.text('Summary'), findsNothing);
    });
  });
}
