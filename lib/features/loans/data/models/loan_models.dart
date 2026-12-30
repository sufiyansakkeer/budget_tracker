import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/loan.dart';
import '../../domain/entities/loan_entry.dart';

/// Loan rows to entities and back.
abstract final class LoanModels {
  static LoanPerson personToEntity(LoanPersonRow row) => LoanPerson(
    id: row.id,
    name: row.name,
    contact: row.contact,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  static LoanPeopleCompanion personToCompanion(LoanPerson p) =>
      LoanPeopleCompanion.insert(
        id: p.id,
        name: p.name,
        contact: Value(p.contact),
        createdAt: Value(p.createdAt),
        updatedAt: Value(p.updatedAt),
      );

  static Loan loanToEntity(LoanRow row, LoanPersonRow person) => Loan(
    id: row.id,
    person: personToEntity(person),
    direction: LoanDirection.fromKey(row.direction) ?? LoanDirection.lent,
    currency: row.currency,
    dueDate: row.dueDate,
    note: row.note,
    setAsideBudgetId: row.setAsideBudgetId,
    wantsSetAside: row.wantsSetAside,
    reminderEnabled: row.reminderEnabled,
    reminderOffsetDays: row.reminderOffsetDays,
    cancelledAt: row.cancelledAt,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  static LoansCompanion loanToCompanion(Loan l) => LoansCompanion.insert(
    id: l.id,
    personId: l.person.id,
    direction: l.direction.key,
    currency: l.currency,
    dueDate: Value(l.dueDate),
    note: Value(l.note),
    setAsideBudgetId: Value(l.setAsideBudgetId),
    wantsSetAside: Value(l.wantsSetAside),
    reminderEnabled: Value(l.reminderEnabled),
    reminderOffsetDays: Value(l.reminderOffsetDays),
    cancelledAt: Value(l.cancelledAt),
    createdAt: Value(l.createdAt),
    updatedAt: Value(l.updatedAt),
  );

  static LoanEntry entryToEntity(LoanEntryRow row) => LoanEntry(
    id: row.id,
    loanId: row.loanId,
    kind: LoanEntryKind.fromKey(row.kind) ?? LoanEntryKind.repayment,
    amount: row.amount,
    date: row.date,
    budgetId: row.budgetId,
    note: row.note,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  static LoanEntriesCompanion entryToCompanion(LoanEntry e) =>
      LoanEntriesCompanion.insert(
        id: e.id,
        loanId: e.loanId,
        kind: e.kind.key,
        amount: e.amount,
        date: e.date,
        budgetId: Value(e.budgetId),
        note: Value(e.note),
        createdAt: Value(e.createdAt),
        updatedAt: Value(e.updatedAt),
      );
}
