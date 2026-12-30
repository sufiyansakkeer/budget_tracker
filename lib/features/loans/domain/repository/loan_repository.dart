import '../entities/loan.dart';
import '../entities/loan_entry.dart';

/// A loan as it is stored: its details and its movements.
typedef LoanRecord = ({Loan loan, List<LoanEntry> entries});

abstract class LoanRepository {
  /// Runs [action] atomically; a throw rolls back every write inside. Joins
  /// an enclosing transaction on the same database.
  Future<T> transaction<T>(Future<T> Function() action);

  /// Every loan, cancelled ones included, newest first.
  Future<List<LoanRecord>> getLoans();
  Future<LoanRecord?> getLoan(String id);

  /// Writes the person, then the loan and its entries. All rows are new.
  Future<void> createLoan(LoanRecord record);

  /// Updates the loan's own row; the person must exist.
  Future<void> updateLoan(Loan loan);

  /// Deletes the loan and its entries.
  Future<void> deleteLoan(String id);

  // People
  Future<List<LoanPerson>> getPeople();

  /// Adds [person], or updates the stored one.
  Future<void> savePerson(LoanPerson person);

  /// Deletes people no loan points at.
  Future<void> deleteUnusedPeople();

  // Entries
  Future<LoanEntry?> getEntry(String id);
  Future<void> createEntry(LoanEntry entry);
  Future<void> updateEntry(LoanEntry entry);
  Future<void> deleteEntry(String id);

  /// How many movements name [budgetId], cancelled loans' included, and how
  /// many borrowed loans it keeps money aside for.
  Future<({int movements, int setAside})> inBudget(String budgetId);
}
