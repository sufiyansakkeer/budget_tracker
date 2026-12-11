import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/day_target.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/entities/budget_filter.dart';
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/monthly_statistics_entity.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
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
import 'package:monivo/core/events/refresh_bus.dart';

ExpenseEntity expense({
  required String id,
  double amount = 100,
  String categoryId = 'food',
  String? note,
  DateTime? date,
  List<String> tags = const [],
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
    tags: tags,
    createdAt: now,
    updatedAt: now,
  );
}

class FakeHistoryRepository implements ExpenseRepository {
  final List<ExpenseEntity> expenses = [
    expense(id: '1', amount: 100, note: 'Lunch'),
    expense(id: '2', amount: 300, note: 'Fuel'),
    expense(id: '3', amount: 200, note: 'Groceries', categoryId: 'grocery'),
  ];

  @override
  Future<void> createExpense(ExpenseEntity expense) async {}
  @override
  Future<void> updateExpense(
    ExpenseEntity expense, {
    bool keepBillId = false,
  }) async {}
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

ExpenseHistoryBloc buildBloc(
  FakeHistoryRepository repository, {
  Future<Map<DateTime, DayTarget>> Function(String budgetId)? dayTargets,
}) {
  return ExpenseHistoryBloc(
    dayTargets: dayTargets,
    getExpensesUseCase: GetExpensesUseCase(repository: repository),
    getExpensesForBudgetsUseCase: GetExpensesForBudgetsUseCase(
      repository: repository,
    ),
    getCategoriesUseCase: GetCategoriesUseCase(repository: repository),
    searchExpensesUseCase: const SearchExpensesUseCase(),
    filterExpensesUseCase: const FilterExpensesUseCase(),
    sortExpensesUseCase: const SortExpensesUseCase(),
    calculateExpenseSummaryUseCase: const CalculateExpenseSummaryUseCase(),
    pageExpensesUseCase: const PageExpensesUseCase(pageSize: 2),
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

void main() {
  late FakeHistoryRepository repository;
  late ExpenseHistoryBloc bloc;

  setUp(() {
    repository = FakeHistoryRepository();
    bloc = buildBloc(repository);
  });

  tearDown(() async {
    await bloc.close();
  });

  test('initial state is initial', () {
    expect(bloc.state.status, ExpenseHistoryStatus.initial);
    expect(bloc.state.allExpenses, isEmpty);
  });

  test('loads expenses and categories', () async {
    bloc.add(const ExpenseHistoryLoad());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.status, ExpenseHistoryStatus.loaded);
    expect(bloc.state.allExpenses.length, 3);
    expect(bloc.state.categories.length, defaultCategories.length);
    expect(bloc.state.summary.totalExpenses, 3);
  });

  test('applies search filter', () async {
    bloc.add(const ExpenseHistoryLoad());
    await Future<void>.delayed(Duration.zero);

    bloc.add(const ExpenseHistorySearchChanged('lunch'));
    await Future<void>.delayed(const Duration(milliseconds: 350));
    expect(bloc.state.visibleExpenses.length, 1);
    expect(bloc.state.visibleExpenses.first.note, 'Lunch');
  });

  test('applies category filter', () async {
    bloc.add(const ExpenseHistoryLoad());
    await Future<void>.delayed(Duration.zero);

    bloc.add(
      const ExpenseHistoryFilterChanged(
        ExpenseHistoryFilter(categoryId: 'food'),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.visibleExpenses.length, 2);
  });

  test('applies sort by amount', () async {
    bloc.add(const ExpenseHistoryLoad());
    await Future<void>.delayed(Duration.zero);

    bloc.add(const ExpenseHistorySortChanged(ExpenseSortOption.highestAmount));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.visibleExpenses.first.amount, 300);
  });

  test('loads more pages', () async {
    bloc.add(const ExpenseHistoryLoad());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.loadedExpenses.length, 2); // page size 2
    expect(bloc.state.hasMore, isTrue);

    bloc.add(const ExpenseHistoryLoadMore());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.loadedExpenses.length, 3);
    expect(bloc.state.hasMore, isFalse);
  });

  test('clears filters restores all', () async {
    bloc.add(const ExpenseHistoryLoad());
    await Future<void>.delayed(Duration.zero);

    bloc.add(
      const ExpenseHistoryFilterChanged(
        ExpenseHistoryFilter(categoryId: 'food'),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.visibleExpenses.length, 2);

    bloc.add(const ExpenseHistoryClearFilters());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.visibleExpenses.length, 3);
  });

  // ──────────────────────────────────────────────────────────────
  // Regression tests for RefreshBuses.expenses subscription
  // Verifies that when expenses change, the history auto-refreshes
  // ──────────────────────────────────────────────────────────────

  test('auto-refreshes when RefreshBuses.expenses notifies', () async {
    // Load initial expenses
    bloc.add(const ExpenseHistoryLoad());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.visibleExpenses.length, 3);

    // Simulate an external expense change (e.g., created by another BLoC)
    RefreshBuses.expenses.notifyChanged();
    await Future<void>.delayed(Duration.zero);

    // Give the async refresh event time to process
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // The bloc should have reloaded the expenses
    // (Status should briefly be 'refreshing' then back to 'loaded')
    expect(bloc.state.status, ExpenseHistoryStatus.loaded);
    expect(bloc.state.visibleExpenses.length, 3);
  });

  test('auto-refreshes when new expense is added externally', () async {
    // Load initial expenses
    bloc.add(const ExpenseHistoryLoad());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.visibleExpenses.length, 3);

    // Simulate adding a new expense externally
    final newExpense = expense(id: '4', amount: 400, note: 'New');
    repository.expenses.add(newExpense);

    // Notify refresh bus (as would happen from ExpenseBloc)
    RefreshBuses.expenses.notifyChanged();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // The bloc should have reloaded and now show 4 expenses
    expect(bloc.state.visibleExpenses.length, 4);
    expect(
      bloc.state.visibleExpenses.any((e) => e.id == '4'),
      isTrue,
      reason: 'Newly added expense should appear in the list',
    );
  });

  test('auto-refreshes even when expense causes overspending', () async {
    // Load initial expenses
    bloc.add(const ExpenseHistoryLoad());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.visibleExpenses.length, 3);

    // Simulate adding an overspent expense externally
    final overspentExpense = expense(
      id: 'overspent-1',
      amount: 5000.0, // Large amount that could cause overspending
      note: 'Big purchase',
    );
    repository.expenses.add(overspentExpense);

    // Notify refresh bus
    RefreshBuses.expenses.notifyChanged();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // CRITICAL: Overspent expense MUST appear in the list
    expect(bloc.state.visibleExpenses.length, 4);
    expect(
      bloc.state.visibleExpenses.any((e) => e.id == 'overspent-1'),
      isTrue,
      reason:
          'Overspent expense must appear in list (not filtered out by amount)',
    );
  });

  group('day targets (blueprint: a ring on each day)', () {
    final aug5 = DateTime(2026, 8, 5);
    final target = DayTarget(date: aug5, target: 1000, spent: 600, result: 400);

    test('the active budget\'s, keyed by date, after a load', () async {
      final asked = <String>[];
      final withTargets = buildBloc(
        repository,
        dayTargets: (id) async {
          asked.add(id);
          return {aug5: target};
        },
      );
      addTearDown(withTargets.close);

      withTargets.add(const ExpenseHistoryLoad());
      await Future<void>.delayed(Duration.zero);
      expect(asked, ['budget-1']);
      expect(withTargets.state.dayTargets, {aug5: target});
    });

    test('none when they cannot be read; the list still loads', () async {
      final failing = buildBloc(
        repository,
        dayTargets: (_) async => throw Exception('disk busy'),
      );
      addTearDown(failing.close);

      failing.add(const ExpenseHistoryLoad());
      await Future<void>.delayed(Duration.zero);
      expect(failing.state.status, ExpenseHistoryStatus.loaded);
      expect(failing.state.dayTargets, isEmpty);
    });
  });

  group('opened for a budget that is not the active one', () {
    BudgetEntity budget(String id, String name) => BudgetEntity(
      id: id,
      name: name,
      monthlyAmount: 30000,
      remainingAmount: 30000,
      currency: 'INR',
      startDate: DateTime(2026, 8, 1),
      endDate: DateTime(2026, 8, 31),
      createdAt: DateTime(2026, 8, 1),
      updatedAt: DateTime(2026, 8, 1),
    );

    ExpenseHistoryBloc twoBudgets() {
      final expenses = _ByBudgetRepository()
        ..expenses.add(
          expense(id: 'trip-1', amount: 900).copyWith(budgetId: 'trip'),
        );
      return ExpenseHistoryBloc(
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
        budgetRepository: _TwoBudgetRepository({
          'budget-1': budget('budget-1', 'Personal'),
          'trip': budget('trip', 'Goa trip'),
        }, activeId: 'budget-1'),
      );
    }

    test('lists that budget and names the one Today follows', () async {
      final pinned = twoBudgets();
      addTearDown(pinned.close);
      pinned.add(const ExpenseHistoryLoad(budgetId: 'trip'));
      await Future<void>.delayed(Duration.zero);

      expect(pinned.state.status, ExpenseHistoryStatus.loaded);
      expect(pinned.state.allExpenses.map((e) => e.id), ['trip-1']);
      expect(pinned.state.activeBudgetName, 'Personal');

      // A reload keeps it.
      pinned.add(const ExpenseHistoryLoad());
      await Future<void>.delayed(Duration.zero);
      expect(pinned.state.allExpenses.map((e) => e.id), ['trip-1']);
    });

    test('Activity itself follows the active budget, naming none', () async {
      final activity = twoBudgets();
      addTearDown(activity.close);
      activity.add(const ExpenseHistoryLoad());
      await Future<void>.delayed(Duration.zero);

      expect(activity.state.allExpenses.map((e) => e.id), ['1', '2', '3']);
      expect(activity.state.activeBudgetName, isNull);
    });
  });
}

/// Expenses read per budget, as the real repository does.
class _ByBudgetRepository extends FakeHistoryRepository {
  @override
  Future<List<ExpenseEntity>> getExpenses({
    String? budgetId,
    DateTime? from,
    DateTime? to,
  }) async => expenses.where((e) => e.budgetId == budgetId).toList();
}

/// Several budgets, one of them active.
class _TwoBudgetRepository extends FakeBudgetRepository {
  final Map<String, BudgetEntity> budgets;
  final String activeId;
  _TwoBudgetRepository(this.budgets, {required this.activeId})
    : super(budget: budgets[activeId]);

  @override
  Future<String?> getActiveBudgetId() async => activeId;
  @override
  Future<BudgetEntity?> getBudgetById(String id) async => budgets[id];
  @override
  Future<List<BudgetEntity>> getAllBudgets({
    BudgetQueryOptions? options,
  }) async => budgets.values.toList();
}
