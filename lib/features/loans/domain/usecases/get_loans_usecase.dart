import '../entities/loan.dart';
import '../repository/loan_repository.dart';
import '../services/loan_ledger.dart';

/// Reads loans with their figures worked out for today.
class GetLoansUseCase {
  final LoanRepository _repository;
  final DateTime Function() _clock;

  GetLoansUseCase({
    required LoanRepository repository,
    DateTime Function()? clock,
  }) : _repository = repository,
       _clock = clock ?? DateTime.now;

  /// Every loan, cancelled ones included, newest first.
  Future<List<LoanLedger>> call({DateTime? referenceDate}) async {
    final today = referenceDate ?? _clock();
    return [
      for (final r in await _repository.getLoans())
        LoanLedger.build(loan: r.loan, entries: r.entries, today: today),
    ];
  }

  /// People already lent to or borrowed from, by name, for the form's
  /// suggestions.
  Future<List<LoanPerson>> people() => _repository.getPeople();

  /// Movements and set-aside loans in [budgetId], for its delete warning
  /// and its currency lock.
  Future<({int movements, int setAside})> inBudget(String budgetId) =>
      _repository.inBudget(budgetId);
}
