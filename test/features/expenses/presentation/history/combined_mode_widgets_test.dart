import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/budget_filter.dart';
import 'package:monivo/features/budget/domain/entities/monthly_statistics_entity.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/budget_info_bottom_sheet.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/budget_selection_sheet.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_empty_state.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_item.dart';

// ── Helpers ────────────────────────────────────────────────────────────

ExpenseEntity expense({
  required String id,
  required String budgetId,
  double amount = 100,
  String categoryId = 'food',
  String? note,
}) {
  final now = DateTime(2026, 8, 20);
  return ExpenseEntity(
    id: id,
    budgetId: budgetId,
    amount: amount,
    categoryId: categoryId,
    note: note,
    date: now,
    time: now,
    createdAt: now,
    updatedAt: now,
  );
}

BudgetEntity budgetEntity({
  required String id,
  required String name,
  double monthlyAmount = 30000,
  double spent = 5000,
}) {
  return BudgetEntity(
    id: id,
    name: name,
    monthlyAmount: monthlyAmount,
    remainingAmount: monthlyAmount - spent,
    currency: 'INR',
    startDate: DateTime(2026, 8, 1),
    endDate: DateTime(2026, 8, 31),
    createdAt: DateTime(2026, 8, 1),
    updatedAt: DateTime(2026, 8, 1),
  );
}

class FakeRepository implements ExpenseRepository {
  final List<ExpenseEntity> expenses;
  FakeRepository(this.expenses);

  @override
  Future<void> createExpense(ExpenseEntity e) async {}
  @override
  Future<void> updateExpense(
    ExpenseEntity e, {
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
  Future<List<ExpenseEntity>> getExpensesForBudgets({
    required List<String> budgetIds,
  }) async => expenses.where((e) => budgetIds.contains(e.budgetId)).toList();

  @override
  Future<List<ExpenseEntity>> getExpensesForBill(String billId) async =>
      expenses.where((e) => e.billId == billId).toList();
  @override
  Future<List<ExpenseCategory>> getCategories() async => defaultCategories;
}

class FakeBudgetRepo implements BudgetRepository {
  @override
  Future<T> transaction<T>(Future<T> Function() action) => action();

  final List<BudgetEntity> budgets;
  FakeBudgetRepo(this.budgets);

  @override
  Future<BudgetEntity?> getActiveBudget() async => budgets.firstOrNull;
  @override
  Future<String?> getActiveBudgetId() async => budgets.firstOrNull?.id;
  @override
  Future<void> setActiveBudgetId(String budgetId) async {}
  @override
  Future<BudgetEntity?> getBudgetById(String id) async =>
      budgets.where((b) => b.id == id).firstOrNull;
  @override
  Future<List<BudgetEntity>> getAllBudgets({
    BudgetQueryOptions? options,
  }) async => budgets;
  @override
  Future<BudgetEntity> createBudget(BudgetEntity b) async => b;
  @override
  Future<BudgetEntity> updateBudget(BudgetEntity b) async => b;
  @override
  Future<void> deleteBudget(String id) async {}
  @override
  Future<BudgetEntity> setBudgetArchived(
    String id, {
    required bool archived,
  }) async => budgets.first;
  @override
  Future<BudgetEntity> duplicateBudget(
    String id, {
    required String newName,
    DateTime? startDate,
    DateTime? endDate,
  }) async => budgets.first;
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
  }) async =>
      BudgetError(BudgetFailure(type: BudgetErrorType.notFound, message: ''));
  @override
  Future<void> updateBudgetRemainingAmount(String budgetId) async {}
  @override
  Future<double> getExpensesTotalInRange(
    String budgetId, {
    required DateTime startDate,
    required DateTime endDate,
  }) async => 0;
}

Widget wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: child),
  );
}

// ── Tests ──────────────────────────────────────────────────────────────

void main() {
  group('ExpenseHistoryItem — combined mode', () {
    testWidgets('shows budget name chip and info icon when in combined mode', (
      tester,
    ) async {
      final entity = expense(
        id: '1',
        budgetId: 'food',
        amount: 250,
        note: 'Pizza',
      );
      await tester.pumpWidget(
        wrap(
          ExpenseHistoryItem(
            expense: entity,
            category: defaultCategories.first,
            budgetName: 'Food',
            onInfoTap: () {},
            onTap: () {},
          ),
        ),
      );

      expect(find.text('Food'), findsWidgets); // category name + budget chip
      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
      expect(find.text('Pizza'), findsOneWidget);
    });

    testWidgets('hides info icon when onInfoTap is null (single budget mode)', (
      tester,
    ) async {
      final entity = expense(
        id: '1',
        budgetId: 'food',
        amount: 250,
        note: 'Pizza',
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

      expect(find.byIcon(Icons.info_outline_rounded), findsNothing);
    });

    testWidgets('hides budget chip when budgetName is null', (tester) async {
      final entity = expense(id: '1', budgetId: 'food', amount: 250);
      await tester.pumpWidget(
        wrap(
          ExpenseHistoryItem(
            expense: entity,
            category: defaultCategories.first,
            onTap: () {},
          ),
        ),
      );

      // Should only find the category name 'Food', not a separate budget chip
      expect(find.text('Food'), findsOneWidget);
    });
  });

  group('BudgetInfoBottomSheet', () {
    testWidgets('displays budget name, amount, date, and time', (tester) async {
      final entity = expense(
        id: '1',
        budgetId: 'food',
        amount: 500,
        note: 'Restaurant',
      );
      final budg = budgetEntity(id: 'food', name: 'Food');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => BudgetInfoBottomSheet.show(
                  context: context,
                  expense: entity,
                  budget: budg,
                  categoryName: 'Food',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Expense information'), findsOneWidget);
      expect(find.text('Budget'), findsOneWidget);
      expect(find.text('Food'), findsWidgets);
      expect(find.text('Amount'), findsOneWidget);
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
    });

    // UX-111: each row's label and value were two stops.
    testWidgets('each row reads as one stop', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: BudgetInfoBottomSheet(
              expense: expense(id: '1', budgetId: 'food', amount: 500),
              budget: budgetEntity(id: 'food', name: 'Household'),
              categoryName: 'Food',
            ),
          ),
        ),
      );
      final row = tester.getSemantics(find.text('Budget'));
      expect(row.label, 'Budget\nHousehold');
      expect(tester.getSemantics(find.text('Household')), same(row));
      handle.dispose();
    });
  });

  group('BudgetSelectionSheet', () {
    testWidgets('shows header and apply button', (tester) async {
      final budgets = [
        budgetEntity(id: 'food', name: 'Food', spent: 2500),
        budgetEntity(id: 'travel', name: 'Travel', spent: 1500),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  await BudgetSelectionSheet.show(
                    context: context,
                    allBudgets: budgets,
                    initiallySelected: ['food'],
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Select budgets'), findsOneWidget);
      expect(find.text('Apply'), findsOneWidget);
      expect(find.text('Select all'), findsOneWidget);
    });

    // UX-081: the SnackBar showed under the sheet; Apply is now off, with
    // the reason beside it.
    testWidgets('with nothing selected, Apply is off and says why', (
      tester,
    ) async {
      final budgets = [budgetEntity(id: 'food', name: 'Food')];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  await BudgetSelectionSheet.show(
                    context: context,
                    allBudgets: budgets,
                    initiallySelected: [],
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Tap Apply with nothing selected
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(find.text('Select at least one budget'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      FilledButton apply() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Apply'),
      );
      expect(apply().onPressed, isNull);
      expect(find.text('Select budgets'), findsOneWidget, reason: 'still open');

      await tester.tap(find.text('Food'));
      await tester.pump();
      expect(find.text('Select at least one budget'), findsNothing);
      expect(apply().onPressed, isNotNull);
    });
  });

  group('ExpenseHistoryEmptyState — combined', () {
    testWidgets('shows empty state with clear filters', (tester) async {
      await tester.pumpWidget(
        wrap(
          ExpenseHistoryEmptyState(
            hasAnyExpenses: true,
            hasSearchQuery: true,
            hasActiveFilters: false,
            onAddFirst: () {},
            onClearFilters: () {},
          ),
        ),
      );

      // Empty state (spec §3.3), for a search alone.
      expect(find.text('Nothing matches this search'), findsOneWidget);
      expect(find.text('Clear search'), findsOneWidget);
    });
  });
}
