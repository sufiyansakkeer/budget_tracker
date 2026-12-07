import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_failure.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';

/// In-memory expenses for bill use cases that create or delete the expense
/// recording a bill payment.
class InMemoryExpenseRepository implements ExpenseRepository {
  final Map<String, ExpenseEntity> store = {};
  final List<String> deletedIds = [];

  InMemoryExpenseRepository([List<ExpenseEntity> expenses = const []]) {
    for (final e in expenses) {
      store[e.id] = e;
    }
  }

  @override
  Future<void> createExpense(ExpenseEntity expense) async =>
      store[expense.id] = expense;

  /// As the real repository: moved to another budget, a bill payment
  /// becomes plain spending unless [keepBillId]; an edit never writes
  /// `bill_id`.
  @override
  Future<void> updateExpense(
    ExpenseEntity expense, {
    bool keepBillId = false,
  }) async {
    final before = store[expense.id];
    if (before == null) return;
    final moved = before.budgetId != expense.budgetId;
    store[expense.id] = expense.copyWith(
      billId: before.billId,
      clearBillId: before.billId == null || (moved && !keepBillId),
    );
  }

  @override
  Future<void> deleteExpense(String id) async {
    store.remove(id);
    deletedIds.add(id);
  }

  @override
  Future<ExpenseEntity?> getExpenseById(String id) async => store[id];

  @override
  Future<List<ExpenseEntity>> getExpenses({
    String? budgetId,
    DateTime? from,
    DateTime? to,
  }) async {
    DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
    return store.values.where((e) {
      if (budgetId != null && e.budgetId != budgetId) return false;
      if (from != null && day(e.date).isBefore(day(from))) return false;
      if (to != null && day(e.date).isAfter(day(to))) return false;
      return true;
    }).toList();
  }

  @override
  Future<List<ExpenseEntity>> getExpensesForBudgets({
    required List<String> budgetIds,
  }) async =>
      store.values.where((e) => budgetIds.contains(e.budgetId)).toList();

  @override
  Future<List<ExpenseEntity>> getExpensesForBill(String billId) async =>
      store.values.where((e) => e.billId == billId).toList();

  @override
  Future<List<ExpenseCategory>> getCategories() async => const [];
}

/// Returns [result] for every payment and records the bill ids it was asked
/// to pay; for BillBloc tests that only check the wiring. [target] answers
/// [targetBudgetFor] (for confirmation dialogs); unset, it throws.
class FakePayBillUseCase implements PayBillUseCase {
  BillResult<BillPaymentOutcome> result;
  BillResult<BudgetEntity>? target;
  final List<String> paidBillIds = [];

  /// What each payment was asked to record, in order.
  final List<
    ({
      String billId,
      double? amount,
      DateTime? date,
      String? budgetId,
      String? categoryId,
      bool asExpense,
    })
  >
  calls = [];

  /// Answers [budgetsFor]; empty by default.
  List<BudgetEntity> budgets;

  FakePayBillUseCase(this.result, {this.target, this.budgets = const []});

  @override
  Future<BillResult<BillPaymentOutcome>> call(
    String billId, {
    double? amount,
    DateTime? date,
    String? budgetId,
    String? categoryId,
  }) async {
    paidBillIds.add(billId);
    calls.add((
      billId: billId,
      amount: amount,
      date: date,
      budgetId: budgetId,
      categoryId: categoryId,
      asExpense: false,
    ));
    return result;
  }

  @override
  Future<BillResult<BillPaymentOutcome>> recordAsExpense(
    String billId, {
    double? amount,
    DateTime? date,
    String? budgetId,
    String? categoryId,
  }) async {
    calls.add((
      billId: billId,
      amount: amount,
      date: date,
      budgetId: budgetId,
      categoryId: categoryId,
      asExpense: true,
    ));
    return result;
  }

  @override
  Future<List<BudgetEntity>> budgetsFor(BillEntity bill, DateTime day) async =>
      budgets;

  @override
  Future<BillResult<BudgetEntity>> targetBudgetFor(String billId) async =>
      target ?? (throw UnimplementedError());
}
