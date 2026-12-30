import 'dart:developer' as developer;

import '../../../../core/domain/entities/budget_entity.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../bills/domain/repository/bill_repository.dart';
import '../../../bills/domain/usecases/mark_bill_paid_usecase.dart';
import '../../../budget/domain/entities/budget_error.dart';
import '../../../budget/domain/entities/monthly_statistics_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/currency_excluded_summary.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../../loans/domain/services/loan_budget_effect.dart';
import '../../../loans/domain/services/loan_set_aside.dart';
import '../../../loans/domain/services/loan_ledger.dart';
import '../../../loans/domain/usecases/get_loans_usecase.dart';
import '../entities/committed_spending.dart';
import '../repository/dashboard_repository.dart';
import '../services/bill_occurrence_enumerator.dart';

/// Today's Safe Spending for budgets, with upcoming bills, money kept aside
/// and the savings goal protected.
///
/// Gathers the inputs (SQL period totals, committed bill payments, unpaid
/// bills) and hands them to [SafeToSpendCalculator]. Every surface that shows
/// a daily amount reads the entity this produces, so the number is the same
/// everywhere.
///
/// "Today" is taken once per call ([referenceDate] or the injected clock,
/// time of day stripped) and used for every budget.
class GetSafeToSpendUseCase {
  final BudgetRepository _budgetRepository;
  final BillRepository _billRepository;
  final DashboardRepository _dashboardRepository;
  final BillOccurrenceEnumerator _enumerator;
  final SafeToSpendCalculator _calculator;

  /// Null = no loans to set money aside for.
  final GetLoansUseCase? _loans;
  final DateTime Function() _clock;

  GetSafeToSpendUseCase({
    required BudgetRepository budgetRepository,
    required BillRepository billRepository,
    required DashboardRepository dashboardRepository,
    required SafeToSpendCalculator calculator,
    BillOccurrenceEnumerator enumerator = const BillOccurrenceEnumerator(),
    GetLoansUseCase? loans,
    DateTime Function()? clock,
  }) : _budgetRepository = budgetRepository,
       _billRepository = billRepository,
       _dashboardRepository = dashboardRepository,
       _calculator = calculator,
       _enumerator = enumerator,
       _loans = loans,
       _clock = clock ?? DateTime.now;

  /// Safe-to-spend for one budget in any phase (running, not started,
  /// ended).
  Future<BudgetResult<SafeToSpendEntity>> call({
    required String budgetId,
    DateTime? referenceDate,
  }) async {
    final budget = await _budgetRepository.getBudgetById(budgetId);
    if (budget == null) {
      return const BudgetError(
        BudgetFailure(
          type: BudgetErrorType.notFound,
          message: 'Budget not found',
        ),
      );
    }
    final results = await callForBudgets([
      budget,
    ], referenceDate: referenceDate ?? _clock());
    final result = results[budget.id];
    if (result == null) {
      return const BudgetError(
        BudgetFailure(
          type: BudgetErrorType.invalidBudget,
          message: "This budget's figures couldn't be calculated",
        ),
      );
    }
    return BudgetSuccess(result);
  }

  /// Safe-to-spend for each of [budgets], keyed by budget id, with one bills
  /// read and one committed-spending read for all of them. Each budget is
  /// evaluated on its own data only; amounts are never pooled.
  ///
  /// [allBudgets] (every known budget, archived included) is used to tell
  /// whether a bill linked to another budget is set aside there; it is read
  /// from the repository when omitted.
  ///
  /// If the bills cannot be read, every result reports its bills as
  /// unavailable (no deduction, status capped) instead of failing.
  ///
  /// A budget whose own data cannot be evaluated (e.g. an amount beyond
  /// what `MoneyMath` accepts) is left out of the map instead of failing
  /// the whole call, so it never takes the other budgets' figures with it.
  Future<Map<String, SafeToSpendEntity>> callForBudgets(
    List<BudgetEntity> budgets, {
    required DateTime referenceDate,
    List<BudgetEntity>? allBudgets,
  }) async {
    final inputs = await _inputs(
      budgets,
      referenceDate: referenceDate,
      allBudgets: allBudgets,
    );
    final results = <String, SafeToSpendEntity>{};
    for (final MapEntry(key: id, value: input) in inputs.entries) {
      try {
        results[id] = _calculator.calculate(input);
      } catch (error, stackTrace) {
        developer.log(
          '[SafeToSpend] Could not evaluate budget $id',
          name: 'SafeToSpend',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    return results;
  }

  /// The engine's input for one budget, read as [call] reads it, so a form
  /// can run [SafeToSpendCalculator.preview] on each change without
  /// reading again. Null when the budget does not exist.
  Future<SafeToSpendInput?> inputFor({
    required String budgetId,
    DateTime? referenceDate,
  }) async {
    final budget = await _budgetRepository.getBudgetById(budgetId);
    if (budget == null) return null;
    final inputs = await _inputs([
      budget,
    ], referenceDate: referenceDate ?? _clock());
    return inputs[budget.id];
  }

  /// Today's Safe Spending of [budgetId] now ([before]) and as it would be
  /// once an expense of [amount] dated [date] is deleted ([after]), from
  /// [SafeToSpendCalculator.withoutExpense]; [committed] for a bill
  /// payment. Null when the budget doesn't exist or isn't running today,
  /// where a delete moves nothing today.
  Future<({SafeToSpendEntity before, SafeToSpendEntity after})?>
  withoutExpense({
    required String budgetId,
    required double amount,
    required DateTime date,
    bool committed = false,
    DateTime? referenceDate,
  }) async {
    final input = await inputFor(
      budgetId: budgetId,
      referenceDate: referenceDate,
    );
    if (input == null) return null;
    final before = _calculator.calculate(input);
    if (!before.isRunning) return null;
    final after = _calculator.withoutExpense(
      input,
      amount: amount,
      date: date,
      committed: committed,
    );
    return (before: before, after: after);
  }

  /// Today's Safe Spending of [budgetId] now ([before]) and as it would be
  /// once [added] expenses are recorded in it ([after]), from
  /// [SafeToSpendCalculator.withExpensesAdded]: an import's preview. Null
  /// when the budget doesn't exist or isn't running today.
  Future<({SafeToSpendEntity before, SafeToSpendEntity after})?>
  withExpensesAdded({
    required String budgetId,
    required List<({double amount, DateTime date})> added,
    DateTime? referenceDate,
  }) async {
    final input = await inputFor(
      budgetId: budgetId,
      referenceDate: referenceDate,
    );
    if (input == null) return null;
    final before = _calculator.calculate(input);
    if (!before.isRunning) return null;
    return (before: before, after: _calculator.withExpensesAdded(input, added));
  }

  /// Today's Safe Spending of [budgetId] now ([before]) and as it would be
  /// once the bill [billId] is linked to it ([after]): its occurrences in
  /// the period set aside, as [LinkBillsToBudgetUseCase] would leave them.
  /// Null when the budget doesn't exist, isn't running today, or the bills
  /// can't be read.
  Future<({SafeToSpendEntity before, SafeToSpendEntity after})?>
  withBillLinked({
    required String budgetId,
    required String billId,
    DateTime? referenceDate,
  }) async {
    final budget = await _budgetRepository.getBudgetById(budgetId);
    if (budget == null) return null;
    final day = referenceDate ?? _clock();
    final before = (await _inputs([budget], referenceDate: day))[budget.id];
    if (before == null || before.commitments == null) return null;
    final after = (await _inputs(
      [budget],
      referenceDate: day,
      billsAs: (bills) => [
        for (final b in bills)
          b.id == billId ? b.copyWith(budgetId: budget.id) : b,
      ],
    ))[budget.id];
    if (after == null) return null;
    final now = _calculator.calculate(before);
    if (!now.isRunning) return null;
    return (before: now, after: _calculator.calculate(after));
  }

  /// [budgetId]'s figures now ([before]) and once the bill [billId] is
  /// marked paid without an expense ([after]): its current occurrence
  /// stops being set aside, as [MarkBillPaidUseCase.settle] would leave the
  /// bill (a repeating bill moves to its next due date). Null when the
  /// budget doesn't exist or the bills can't be read.
  Future<({SafeToSpendEntity before, SafeToSpendEntity after})?>
  withBillPaidOutside({
    required String budgetId,
    required String billId,
    DateTime? referenceDate,
  }) async {
    final budget = await _budgetRepository.getBudgetById(budgetId);
    if (budget == null) return null;
    final day = referenceDate ?? _clock();
    final before = (await _inputs([budget], referenceDate: day))[budget.id];
    if (before == null || before.commitments == null) return null;
    final after = (await _inputs(
      [budget],
      referenceDate: day,
      billsAs: (bills) => [
        for (final b in bills)
          b.id == billId ? MarkBillPaidUseCase.settle(b, day) : b,
      ],
    ))[budget.id];
    if (after == null) return null;
    return (
      before: _calculator.calculate(before),
      after: _calculator.calculate(after),
    );
  }

  /// One read of bills and committed spending for all of [budgets], then
  /// each budget's statistics, as engine inputs keyed by budget id.
  /// [billsAs], when given, changes the bills read before they are used
  /// (a link not yet made).
  Future<Map<String, SafeToSpendInput>> _inputs(
    List<BudgetEntity> budgets, {
    required DateTime referenceDate,
    List<BudgetEntity>? allBudgets,
    List<BillEntity> Function(List<BillEntity>)? billsAs,
  }) async {
    if (budgets.isEmpty) return const {};
    final today = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );

    // Loans that can't be read leave out money that is owed, so the bills
    // are reported as unavailable too: the figure says it may be too high.
    final stored = await _readLoans(today);
    final read = stored == null ? null : await _readBills();
    final bills = read == null || billsAs == null ? read : billsAs(read);
    final budgetsById = <String, BudgetEntity>{
      if (bills != null || (stored?.isNotEmpty ?? false))
        for (final b in allBudgets ?? await _budgetRepository.getAllBudgets())
          b.id: b,
      for (final b in budgets) b.id: b,
    };
    // A figure for a later morning asks who keeps the money aside by then.
    final loans = LoanSetAside.settled(
      stored ?? const [],
      budgets: budgetsById.values,
      today: today,
    );
    final committed = await _dashboardRepository.getCommittedSpending(
      budgets: budgets,
      today: today,
    );

    final inputs = <String, SafeToSpendInput>{};
    for (final budget in budgets) {
      final statistics = await _budgetRepository.getBudgetStatistics(
        budget.id,
        referenceDate: today,
      );
      inputs[budget.id] = _input(
        budget,
        statistics: statistics,
        paid: committed[budget.id] ?? CommittedSpending.zero,
        bills: bills,
        loans: loans,
        budgetsById: budgetsById,
        today: today,
      );
    }
    return inputs;
  }

  /// The pure part for one budget: its bill commitments and the input.
  SafeToSpendInput _input(
    BudgetEntity budget, {
    required MonthlyStatisticsEntity statistics,
    required CommittedSpending paid,
    required List<BillEntity>? bills,
    required List<LoanLedger> loans,
    required Map<String, BudgetEntity> budgetsById,
    required DateTime today,
  }) {
    final commitments = bills == null
        ? null
        : _enumerator.forBudget(
            budget: budget,
            bills: bills,
            budgetsById: budgetsById,
            today: today,
          );

    return SafeToSpendInput(
      budgetId: budget.id,
      budgetName: budget.name,
      currency: budget.currency,
      startDate: budget.startDate,
      endDate: budget.endDate,
      today: today,
      budgetAmount: budget.monthlyAmount,
      periodSpent: statistics.totalSpent,
      // The statistics' today total is not clipped to the period.
      todaySpent: budget.isActiveOn(today) ? statistics.todaySpending : 0,
      committedSpentInPeriod: paid.periodTotal,
      committedSpentToday: paid.todayTotal,
      commitments: commitments?.occurrences,
      loanEffect: statistics.loanEffect,
      loansToday: LoanBudgetEffect.onDay(
        loans,
        budgetId: budget.id,
        currency: budget.currency,
        start: budget.startDate,
        end: budget.endDate,
        today: today,
      ),
      loanCommitments: budget.isArchived
          ? const []
          : LoanBudgetEffect.setAside(
              loans,
              budgetId: budget.id,
              currency: budget.currency,
              end: budget.endDate,
              today: today,
            ),
      currencyExcluded:
          commitments?.currencyExcluded ?? CurrencyExcludedSummary.none,
      unlinked: commitments?.unlinked ?? UnlinkedCommitmentSummary.none,
      reservedAmount: budget.reservedAmount,
      savingsTarget: budget.savingsTarget,
    );
  }

  /// Every loan on [today], or null when they cannot be read.
  Future<List<LoanLedger>?> _readLoans(DateTime today) async {
    final loans = _loans;
    if (loans == null) return const [];
    try {
      return await loans(referenceDate: today);
    } catch (error, stackTrace) {
      developer.log(
        '[SafeToSpend] Could not read loans',
        name: 'SafeToSpend',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// All bills, or null when they cannot be read (reported as unavailable).
  Future<List<BillEntity>?> _readBills() async {
    try {
      return await _billRepository.getBills();
    } catch (error, stackTrace) {
      developer.log(
        '[SafeToSpend] Could not read bills',
        name: 'SafeToSpend',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }
}
