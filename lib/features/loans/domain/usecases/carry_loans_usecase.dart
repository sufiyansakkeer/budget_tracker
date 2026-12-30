import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../entities/loan.dart';
import '../entities/loan_entry.dart';
import '../repository/loan_repository.dart';
import '../services/loan_ledger.dart';
import '../services/loan_set_aside.dart';

/// What a new period took over from the budget before it, as it was, so
/// starting the period can be undone.
class CarriedLoans {
  final List<LoanEntry> entries;
  final List<Loan> setAside;

  const CarriedLoans({this.entries = const [], this.setAside = const []});

  static const none = CarriedLoans();

  bool get isEmpty => entries.isEmpty && setAside.isEmpty;
}

/// Moves loans along when one budget period takes over from another, as its
/// bills and today's expenses do. Runs inside the caller's transaction.
class CarryLoansUseCase {
  final LoanRepository _repository;
  final BudgetRepository _budgets;
  final DateTime Function() _clock;

  CarryLoansUseCase({
    required LoanRepository repository,
    required BudgetRepository budgets,
    DateTime Function()? clock,
  }) : _repository = repository,
       _budgets = budgets,
       _clock = clock ?? DateTime.now;

  /// [period] takes over borrowed money kept aside ([LoanSetAside]) and,
  /// with [movementsFrom], the movements the budget before it ([after])
  /// holds from that day on: the day a period cut short hands over.
  Future<CarriedLoans> call(
    BudgetEntity period, {
    required BudgetEntity? after,
    DateTime? movementsFrom,
    DateTime? today,
  }) => _repository.transaction(() async {
    final now = _clock();
    final loans = [
      for (final r in await _repository.getLoans())
        LoanLedger.build(loan: r.loan, entries: r.entries, today: today ?? now),
    ];
    final budgets = await _budgets.getAllBudgets();
    final setAside = [
      for (final l in LoanSetAside.takenOverBy(
        period,
        after: after,
        today: today ?? now,
        loans: loans,
        budgets: budgets,
      ))
        if (l.loan.setAsideBudgetId != period.id) l.loan,
    ];
    final entries = [
      if (after != null && movementsFrom != null)
        for (final l in loans)
          for (final e in l.entries)
            if (e.budgetId == after.id &&
                !e.date.dateOnly.isBefore(movementsFrom.dateOnly))
              e,
    ];
    for (final loan in setAside) {
      await _repository.updateLoan(
        loan.copyWith(setAsideBudgetId: period.id, updatedAt: now),
      );
    }
    for (final entry in entries) {
      await _repository.updateEntry(
        entry.copyWith(budgetId: period.id, updatedAt: now),
      );
    }
    if (entries.isNotEmpty) await _refresh({period.id, ?after?.id});
    return CarriedLoans(entries: entries, setAside: setAside);
  });

  /// Hands borrowed money kept aside to the budget that should keep it now
  /// ([LoanSetAside.holderId]): a period planned ahead takes over on its
  /// first day, and dates edited on a budget are followed. True when any
  /// loan changed.
  Future<bool> settle() => _repository.transaction(() async {
    final now = _clock();
    final rows = await _repository.getLoans();
    if (rows.isEmpty) return false;
    final budgets = await _budgets.getAllBudgets();
    var changed = false;
    for (final r in rows) {
      final loan = r.loan;
      final id = LoanSetAside.holderId(
        LoanLedger.build(loan: loan, entries: r.entries, today: now),
        budgets: budgets,
        today: now,
      );
      if (id == loan.setAsideBudgetId) continue;
      await _repository.updateLoan(
        loan.copyWith(
          setAsideBudgetId: id,
          clearSetAside: id == null,
          updatedAt: now,
        ),
      );
      changed = true;
    }
    return changed;
  });

  /// Puts [carried] back where it was. Loan movements added to the new
  /// period [periodId] since then go to [back] too, when its dates hold
  /// them, so undoing a period never cuts a movement loose from its budget.
  Future<void> undo(
    CarriedLoans carried, {
    required String periodId,
    BudgetEntity? back,
  }) => _repository.transaction(() async {
    final now = _clock();
    final asides = {for (final l in carried.setAside) l.id: l.setAsideBudgetId};
    final before = {for (final e in carried.entries) e.id: e.budgetId};
    for (final r in await _repository.getLoans()) {
      final loan = r.loan;
      if (loan.setAsideBudgetId == periodId && asides.containsKey(loan.id)) {
        final id = asides[loan.id];
        await _repository.updateLoan(
          loan.copyWith(
            setAsideBudgetId: id,
            clearSetAside: id == null,
            updatedAt: now,
          ),
        );
      }
      for (final e in r.entries) {
        if (e.budgetId != periodId) continue;
        final id =
            before[e.id] ??
            (back != null &&
                    back.currency == loan.currency &&
                    back.isActiveOn(e.date)
                ? back.id
                : null);
        if (id == null) continue;
        await _repository.updateEntry(e.copyWith(budgetId: id, updatedAt: now));
      }
    }
    await _refresh({periodId, ...before.values.nonNulls, ?back?.id});
  });

  Future<void> _refresh(Set<String> budgetIds) async {
    for (final id in budgetIds) {
      await _budgets.updateBudgetRemainingAmount(id);
    }
  }
}
