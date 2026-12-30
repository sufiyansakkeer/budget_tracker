import 'package:drift/drift.dart' show Value;
import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/features/bills/data/datasource/bill_local_datasource_impl.dart';
import 'package:monivo/features/bills/data/repository/bill_repository_impl.dart';
import 'package:monivo/features/budget/data/datasource/budget_local_datasource_impl.dart';
import 'package:monivo/features/budget/data/repository/budget_repository_impl.dart';
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/dashboard/data/datasource/dashboard_local_datasource_impl.dart';
import 'package:monivo/features/dashboard/data/repository/dashboard_repository_impl.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_day_targets_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/loans/data/repository/loan_repository_impl.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';
import 'package:monivo/features/loans/domain/entities/loan_failure.dart';
import 'package:monivo/features/loans/domain/services/loan_ledger.dart';
import 'package:monivo/features/loans/domain/usecases/carry_loans_usecase.dart';
import 'package:monivo/features/loans/domain/usecases/get_loans_usecase.dart';
import 'package:monivo/features/loans/domain/usecases/loan_repayment_usecase.dart';
import 'package:monivo/features/loans/domain/usecases/manage_loan_usecase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/in_memory_database.dart';

/// Loans over the real repositories and one in-memory database. "Today" is
/// 10 August 2026, in the worked example's budget: ₹30,000 for August, with
/// ₹2,500 kept aside and a ₹3,000 goal, ₹5,700 spent and ₹300 of it today.
class LoansHarness {
  final AppDatabase db;
  final BudgetRepositoryImpl budgets;
  final LoanRepositoryImpl loans;
  DateTime now = DateTime(2026, 8, 10, 15);

  LoansHarness._(this.db, this.budgets, this.loans);

  late final manage = ManageLoanUseCase(
    repository: loans,
    budgets: budgets,
    clock: () => now,
  );
  late final repay = LoanRepaymentUseCase(
    repository: loans,
    budgets: budgets,
    clock: () => now,
  );
  late final getLoans = GetLoansUseCase(repository: loans, clock: () => now);
  late final carry = CarryLoansUseCase(
    repository: loans,
    budgets: budgets,
    clock: () => now,
  );
  late final _dashboard = DashboardRepositoryImpl(
    localDataSource: DashboardLocalDataSourceImpl(database: db),
  );
  late final safeToSpend = GetSafeToSpendUseCase(
    budgetRepository: budgets,
    billRepository: BillRepositoryImpl(
      localDataSource: BillLocalDataSourceImpl(database: db),
    ),
    dashboardRepository: _dashboard,
    calculator: calculator,
    loans: getLoans,
    clock: () => now,
  );
  late final dayTargets = GetDayTargetsUseCase(
    safeToSpend: safeToSpend,
    repository: _dashboard,
    calculator: calculator,
    loans: getLoans,
  );
  final calculator = SafeToSpendCalculator(BudgetCalculationService());

  static Future<LoansHarness> open() async {
    SharedPreferences.setMockInitialValues({});
    final db = await createInMemoryDatabase();
    final harness = LoansHarness._(
      db,
      BudgetRepositoryImpl(
        localDataSource: BudgetLocalDataSourceImpl(
          database: db,
          sharedPreferences: await SharedPreferences.getInstance(),
        ),
        calculationService: BudgetCalculationService(),
        clock: () => DateTime(2026, 8, 10),
      ),
      LoanRepositoryImpl(database: db),
    );
    await harness.addBudget('aug', name: 'August', reserved: 2500, goal: 3000);
    await harness.addBudget(
      'sep',
      name: 'September',
      start: DateTime(2026, 9, 1),
      end: DateTime(2026, 9, 30),
    );
    await harness.addBudget('usd', name: 'Trip', currency: 'USD');
    await harness.addExpense('e1', 5400, DateTime(2026, 8, 5));
    await harness.addExpense('e2', 300, DateTime(2026, 8, 10));
    for (final id in ['aug', 'sep', 'usd']) {
      await harness.budgets.updateBudgetRemainingAmount(id);
    }
    return harness;
  }

  Future<void> close() => db.close();

  Future<void> addBudget(
    String id, {
    required String name,
    double amount = 30000,
    String currency = 'INR',
    DateTime? start,
    DateTime? end,
    double? reserved,
    double? goal,
  }) => db
      .into(db.budgets)
      .insert(
        BudgetsCompanion.insert(
          id: id,
          name: name,
          monthlyAmount: amount,
          remainingAmount: amount,
          currency: currency,
          startDate: start ?? DateTime(2026, 8, 1),
          endDate: end ?? DateTime(2026, 8, 31),
          reservedAmount: Value(reserved),
          savingsTarget: Value(goal),
        ),
      );

  Future<void> addExpense(
    String id,
    double amount,
    DateTime date, {
    String budgetId = 'aug',
  }) async {
    final category = await (db.select(db.categories)..limit(1)).getSingle();
    await db
        .into(db.expenses)
        .insert(
          ExpensesCompanion.insert(
            id: id,
            budgetId: budgetId,
            amount: amount,
            categoryId: category.id,
            date: date,
          ),
        );
  }

  LoanDraft draft({
    String id = 'l1',
    LoanDirection direction = LoanDirection.lent,
    double amount = 10000,
    String currency = 'INR',
    DateTime? date,
    String? budgetId = 'aug',
    String person = 'Rahul',
    String? contact,
    DateTime? due,
    String? note,
    String? setAside,
    bool reminder = false,
  }) => LoanDraft(
    id: id,
    direction: direction,
    amount: amount,
    currency: currency,
    date: date ?? now,
    budgetId: budgetId,
    personName: person,
    contact: contact,
    dueDate: due,
    note: note,
    setAsideBudgetId: setAside,
    reminderEnabled: reminder,
  );

  Future<LoanLedger> lend(double amount, {String id = 'l1', DateTime? due}) =>
      ok(manage.create(draft(id: id, amount: amount, due: due)));

  Future<LoanLedger> borrow(
    double amount, {
    String id = 'l1',
    DateTime? due,
    String? setAside,
    String? budgetId = 'aug',
  }) => ok(
    manage.create(
      draft(
        id: id,
        direction: LoanDirection.borrowed,
        amount: amount,
        person: 'Meera',
        due: due,
        setAside: setAside,
        budgetId: budgetId,
      ),
    ),
  );

  Future<LoanLedger> pay(
    double amount, {
    String entry = 'r1',
    String loan = 'l1',
    String? budgetId = 'aug',
    DateTime? date,
    bool letRestGo = false,
  }) => ok(
    repay.record(
      entryId: entry,
      loanId: loan,
      amount: amount,
      date: date ?? now,
      budgetId: budgetId,
      letRestGo: letRestGo,
    ),
  );

  Future<T> ok<T>(Future<LoanResult<T>> result) async => switch (await result) {
    LoanSuccess(:final data) => data,
    LoanError(:final failure) => throw StateError(failure.message),
  };

  Future<LoanFailure> refused<T>(Future<LoanResult<T>> result) async =>
      switch (await result) {
        LoanError(:final failure) => failure,
        LoanSuccess() => throw StateError('was not refused'),
      };

  Future<SafeToSpendEntity> figures([String budget = 'aug']) async =>
      switch (await safeToSpend(budgetId: budget)) {
        BudgetSuccess(:final data) => data,
        BudgetError(:final failure) => throw StateError(failure.message),
      };

  /// The budget row's stored remaining amount.
  Future<double> remaining([String budget = 'aug']) async =>
      (await budgets.getBudgetById(budget))!.remainingAmount;
}
