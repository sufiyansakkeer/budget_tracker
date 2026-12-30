import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/loan.dart';
import '../../domain/entities/loan_entry.dart';
import '../../domain/repository/loan_repository.dart';
import '../models/loan_models.dart';

class LoanRepositoryImpl implements LoanRepository {
  final AppDatabase database;

  LoanRepositoryImpl({required this.database});

  @override
  Future<T> transaction<T>(Future<T> Function() action) =>
      database.transaction(action);

  @override
  Future<List<LoanRecord>> getLoans() => _read();

  @override
  Future<LoanRecord?> getLoan(String id) async => (await _read(id)).firstOrNull;

  /// Loans and entries read in one transaction, so a write landing between
  /// the two can't leave a loan without its amount.
  Future<List<LoanRecord>> _read([String? id]) =>
      database.transaction(() async {
        final loans =
            database.select(database.loans).join([
              innerJoin(
                database.loanPeople,
                database.loanPeople.id.equalsExp(database.loans.personId),
              ),
            ])..orderBy([
              OrderingTerm.desc(database.loans.createdAt),
              OrderingTerm.desc(database.loans.id),
            ]);
        final entries = database.select(database.loanEntries);
        if (id != null) {
          loans.where(database.loans.id.equals(id));
          entries.where((e) => e.loanId.equals(id));
        }
        final loanRows = await loans.get();
        if (loanRows.isEmpty) return const [];
        final byLoan = <String, List<LoanEntry>>{};
        for (final row in await entries.get()) {
          (byLoan[row.loanId] ??= []).add(LoanModels.entryToEntity(row));
        }
        return [
          for (final row in loanRows)
            (
              loan: LoanModels.loanToEntity(
                row.readTable(database.loans),
                row.readTable(database.loanPeople),
              ),
              entries: byLoan[row.readTable(database.loans).id] ?? const [],
            ),
        ];
      });

  @override
  Future<void> createLoan(LoanRecord record) async {
    await savePerson(record.loan.person);
    await database
        .into(database.loans)
        .insert(LoanModels.loanToCompanion(record.loan));
    for (final entry in record.entries) {
      await createEntry(entry);
    }
  }

  @override
  Future<void> updateLoan(Loan loan) async {
    await (database.update(database.loans)..where((l) => l.id.equals(loan.id)))
        .write(LoanModels.loanToCompanion(loan));
  }

  @override
  Future<void> deleteLoan(String id) async {
    await (database.delete(database.loans)..where((l) => l.id.equals(id))).go();
  }

  @override
  Future<List<LoanPerson>> getPeople() async {
    final rows = await (database.select(
      database.loanPeople,
    )..orderBy([(p) => OrderingTerm.asc(p.name.lower())])).get();
    return rows.map(LoanModels.personToEntity).toList();
  }

  @override
  Future<void> savePerson(LoanPerson person) async {
    await database
        .into(database.loanPeople)
        .insertOnConflictUpdate(LoanModels.personToCompanion(person));
  }

  @override
  Future<void> deleteUnusedPeople() async {
    final used = database.selectOnly(database.loans)
      ..addColumns([database.loans.personId]);
    await (database.delete(
      database.loanPeople,
    )..where((p) => p.id.isNotInQuery(used))).go();
  }

  @override
  Future<LoanEntry?> getEntry(String id) async {
    final row = await (database.select(
      database.loanEntries,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    return row == null ? null : LoanModels.entryToEntity(row);
  }

  @override
  Future<void> createEntry(LoanEntry entry) async {
    await database
        .into(database.loanEntries)
        .insert(LoanModels.entryToCompanion(entry));
  }

  @override
  Future<void> updateEntry(LoanEntry entry) async {
    await (database.update(database.loanEntries)
          ..where((e) => e.id.equals(entry.id)))
        .write(LoanModels.entryToCompanion(entry));
  }

  @override
  Future<void> deleteEntry(String id) async {
    await (database.delete(
      database.loanEntries,
    )..where((e) => e.id.equals(id))).go();
  }

  @override
  Future<({int movements, int setAside})> inBudget(String budgetId) async {
    final entries = database.loanEntries.id.count();
    final loans = database.loans.id.count();
    final movements =
        await (database.selectOnly(database.loanEntries)
              ..addColumns([entries])
              ..where(database.loanEntries.budgetId.equals(budgetId)))
            .getSingle();
    final setAside =
        await (database.selectOnly(database.loans)
              ..addColumns([loans])
              ..where(database.loans.setAsideBudgetId.equals(budgetId)))
            .getSingle();
    return (
      movements: movements.read(entries) ?? 0,
      setAside: setAside.read(loans) ?? 0,
    );
  }
}
