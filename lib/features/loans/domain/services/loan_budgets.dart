import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../usecases/loan_write.dart';
import 'loan_budget_effect.dart';
import 'loan_ledger.dart';

/// One running budget before and after a change to a loan.
class LoanBudgetChange {
  final BudgetEntity budget;
  final SafeToSpendEntity before;
  final SafeToSpendEntity after;

  const LoanBudgetChange({
    required this.budget,
    required this.before,
    required this.after,
  });

  /// How short the change leaves the budget, or 0 when it isn't the change
  /// that does: a budget that was already as short stays as it was.
  double get shortBy =>
      after.shortfall > before.shortfall ? after.shortfall : 0;
}

/// The budgets a loan can move money in or out of, with what each has left
/// today, so a form or a sheet can show what a change does before it is
/// saved. Every figure is the engine's.
class LoanBudgets {
  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());

  final DateTime today;

  /// Every loan as it is stored.
  final List<LoanLedger> loans;

  /// Every budget, archived ones included.
  final List<BudgetEntity> budgets;

  /// The engine's input for each budget whose period holds [today].
  final Map<String, SafeToSpendInput> running;
  final String? activeId;

  const LoanBudgets({
    required this.today,
    required this.loans,
    required this.budgets,
    required this.running,
    this.activeId,
  });

  BudgetEntity? byId(String? id) {
    for (final b in budgets) {
      if (b.id == id) return b;
    }
    return null;
  }

  bool hasEnded(BudgetEntity b) => b.endDate.dateOnly.isBefore(today.dateOnly);

  /// [id]'s figures today; null for a budget not running.
  SafeToSpendEntity? figures(String id) => switch (running[id]) {
    final input? => _calculator.calculate(input),
    null => null,
  };

  /// The budgets a movement in [currency] on [date] can name: the active
  /// one first, then the others running, then the ended. [keep] stays
  /// listed whatever its dates: an entry keeps the budget it has.
  List<BudgetEntity> choices({
    required String currency,
    required DateTime date,
    String? keep,
  }) {
    int rank(BudgetEntity b) => b.id == activeId
        ? 0
        : hasEnded(b)
        ? 2
        : 1;
    return [
      for (final b in budgets)
        if (b.currency == currency &&
            (b.id == keep ||
                (!b.isArchived &&
                    LoanWrite.refusal(b, currency: currency, date: date) ==
                        null)))
          b,
    ]..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : a.name.compareTo(b.name);
    });
  }

  /// [id] when it can take the movement, else the budget to use instead:
  /// the active one, or another that runs. Null when none can.
  String? fitting(
    String? id, {
    required String currency,
    required DateTime date,
  }) {
    final can = choices(currency: currency, date: date);
    if (id != null && can.any((b) => b.id == id)) return id;
    return can.where((b) => !hasEnded(b)).firstOrNull?.id ??
        can.firstOrNull?.id;
  }

  /// [loans] with [ledger] in place of the stored one, or added.
  List<LoanLedger> having(LoanLedger ledger) => [
    for (final l in loans)
      if (l.loan.id != ledger.loan.id) l,
    ledger,
  ];

  /// What [ledger] does to the running budgets it touches, now or as
  /// stored: those whose figures move, and [always] even when they don't.
  List<LoanBudgetChange> changes(LoanLedger ledger, {String? always}) {
    final stored = loans.where((l) => l.loan.id == ledger.loan.id).firstOrNull;
    final after = having(ledger);
    return [
      for (final id in {?always, ...ledger.budgetIds, ...?stored?.budgetIds})
        if (_change(id, after) case final change?)
          if (id == always ||
              change.before.rawSpendable != change.after.rawSpendable)
            change,
    ];
  }

  LoanBudgetChange? _change(String id, List<LoanLedger> after) {
    final input = running[id];
    final budget = byId(id);
    if (input == null || budget == null) return null;
    return LoanBudgetChange(
      budget: budget,
      before: _calculator.calculate(input),
      after: _calculator.calculate(
        LoanBudgetEffect.preview(input, before: loans, after: after),
      ),
    );
  }
}
