import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../l10n/l10n.dart';
import '../entities/loan.dart';
import '../entities/loan_entry.dart';
import '../entities/loan_failure.dart';
import '../services/loan_ledger.dart';
import '../services/loan_set_aside.dart';
import 'loan_write.dart';

/// What the loan form holds when it is saved.
class LoanDraft {
  /// Made once when the form opens, so a second tap on Save can't add the
  /// loan twice.
  final String id;
  final LoanDirection direction;
  final double amount;
  final String currency;
  final DateTime date;

  /// The budget the money left or reached; null = not from a budget.
  final String? budgetId;
  final String personName;
  final String? contact;
  final DateTime? dueDate;
  final String? note;

  /// Borrowed only: the budget keeping money aside for it.
  final String? setAsideBudgetId;

  /// False when the person turned that off.
  final bool wantsSetAside;
  final bool reminderEnabled;
  final int reminderOffsetDays;

  const LoanDraft({
    required this.id,
    required this.direction,
    required this.amount,
    required this.currency,
    required this.date,
    this.budgetId,
    required this.personName,
    this.contact,
    this.dueDate,
    this.note,
    this.setAsideBudgetId,
    this.wantsSetAside = true,
    this.reminderEnabled = false,
    this.reminderOffsetDays = 1,
  });
}

/// Creates, edits, cancels, brings back and deletes loans.
///
/// Callers notify the loan and budget buses after a successful write; this
/// use case notifies nothing.
class ManageLoanUseCase extends LoanWrite {
  ManageLoanUseCase({
    required super.repository,
    required super.budgets,
    super.clock,
  });

  Future<LoanResult<LoanLedger>> create(LoanDraft draft) =>
      write('create loan', () async {
        // A second tap on Save finds the first one's loan.
        if (await repository.getLoan(draft.id) != null) {
          final stored = await ledgerOf(draft.id);
          return (before: null, after: null, data: stored);
        }
        final amount = checkedAmount(draft.amount, draft.currency);
        await _checkDates(draft);
        final now = clock();
        final loan = Loan(
          id: draft.id,
          person: await _personFor(draft, now: now),
          direction: draft.direction,
          currency: draft.currency,
          dueDate: draft.dueDate?.dateOnly,
          note: LoanWrite.cleaned(draft.note),
          setAsideBudgetId: draft.setAsideBudgetId,
          wantsSetAside: draft.wantsSetAside,
          reminderEnabled: draft.reminderEnabled && draft.dueDate != null,
          reminderOffsetDays: draft.reminderOffsetDays,
          createdAt: now,
          updatedAt: now,
        );
        final principal = LoanEntry(
          id: '${draft.id}_principal',
          loanId: draft.id,
          kind: LoanEntryKind.principal,
          amount: amount,
          date: draft.date.dateOnly,
          budgetId: draft.budgetId,
          createdAt: now,
          updatedAt: now,
        );
        await repository.createLoan((loan: loan, entries: [principal]));
        final saved = await ledgerOf(loan.id);
        return (before: null, after: saved, data: saved);
      });

  /// Saves the form over the stored loan. The direction and currency are
  /// refused once something was repaid; the amount can't go below what was
  /// repaid and let go, nor the date past the first repayment.
  Future<LoanResult<LoanLedger>> update(LoanDraft draft) =>
      write('update loan', () async {
        final before = await ledgerOf(draft.id);
        final old = before.loan;
        if (old.isCancelled) _refuseCancelled();
        final amount = checkedAmount(draft.amount, draft.currency);
        if (before.hasRepayments) {
          if (draft.currency != old.currency ||
              draft.direction != old.direction) {
            throw LoanRefused(
              LoanErrorType.hasRepayments,
              L10n.current.loanLockedByRepayments,
            );
          }
          final money = MoneyMath.forCurrency(old.currency);
          final settledU =
              money.toUnits(before.repaid) + money.toUnits(before.writtenOff);
          if (money.toUnits(amount) < settledU) {
            throw LoanRefused(
              LoanErrorType.tooMuch,
              L10n.current.loanBelowRepaid(
                LoanWrite.money(money.toAmount(settledU), old.currency),
              ),
            );
          }
          final first = before.repayments.first.date.dateOnly;
          if (draft.date.dateOnly.isAfter(first)) {
            throw LoanRefused(
              LoanErrorType.invalidInput,
              L10n.current.loanStartAfterRepayment(AppDates.dayMonth(first)),
            );
          }
        }
        // A budget that no longer covers the stored date is only checked
        // when the money, its date or its budget changes.
        final principal = before.principal;
        final moved =
            draft.budgetId != principal.budgetId ||
            draft.date.dateOnly != principal.date.dateOnly ||
            draft.currency != old.currency;
        await _checkDates(draft, checkBudgetDates: moved);
        final now = clock();
        final loan = Loan(
          id: old.id,
          person: await _personFor(draft, now: now, current: old.person),
          direction: draft.direction,
          currency: draft.currency,
          dueDate: draft.dueDate?.dateOnly,
          note: LoanWrite.cleaned(draft.note),
          setAsideBudgetId: draft.setAsideBudgetId,
          wantsSetAside: draft.wantsSetAside,
          reminderEnabled: draft.reminderEnabled && draft.dueDate != null,
          reminderOffsetDays: draft.reminderOffsetDays,
          createdAt: old.createdAt,
          updatedAt: now,
        );
        await repository.savePerson(loan.person);
        await repository.updateLoan(loan);
        await repository.updateEntry(
          principal.copyWith(
            amount: amount,
            date: draft.date.dateOnly,
            budgetId: draft.budgetId,
            clearBudget: draft.budgetId == null,
            updatedAt: now,
          ),
        );
        await repository.deleteUnusedPeople();
        final after = await ledgerOf(old.id);
        return (before: before, after: after, data: after);
      });

  /// Gives a loan another due date, or none. Unless it was turned off,
  /// setting it aside is worked out again: it stays with its budget while
  /// the new date fits, else goes to the budget that covers the date, else
  /// is released.
  Future<LoanResult<LoanLedger>> changeDueDate(String id, DateTime? due) =>
      write('change due date', () async {
        final before = await ledgerOf(id);
        final old = before.loan;
        if (old.isCancelled) _refuseCancelled();
        if (due != null &&
            due.dateOnly.isBefore(before.principal.date.dateOnly)) {
          throw LoanRefused(
            LoanErrorType.invalidInput,
            L10n.current.loanDueBeforeStart,
          );
        }
        final aside = !old.wantsSetAside
            ? null
            : LoanSetAside.budgetFor(
                direction: old.direction,
                currency: old.currency,
                dueDate: due,
                budgets: await budgets.getAllBudgets(),
                today: clock(),
                preferred: [old.setAsideBudgetId],
                from: before.principal.budgetId,
              )?.id;
        await repository.updateLoan(
          old.copyWith(
            dueDate: due?.dateOnly,
            clearDueDate: due == null,
            setAsideBudgetId: aside,
            clearSetAside: aside == null,
            reminderEnabled: old.reminderEnabled && due != null,
            updatedAt: clock(),
          ),
        );
        final after = await ledgerOf(id);
        return (before: before, after: after, data: after);
      });

  /// Takes the loan out of every figure and keeps its history. [restore]
  /// puts it back.
  Future<LoanResult<LoanLedger>> cancel(String id) => _setCancelled(id, true);

  Future<LoanResult<LoanLedger>> restore(String id) => _setCancelled(id, false);

  Future<LoanResult<LoanLedger>> _setCancelled(String id, bool cancelled) =>
      write(cancelled ? 'cancel loan' : 'restore loan', () async {
        final before = await ledgerOf(id);
        final now = clock();
        await repository.updateLoan(
          before.loan.copyWith(
            cancelledAt: now,
            clearCancelled: !cancelled,
            updatedAt: now,
          ),
        );
        final after = await ledgerOf(id);
        return (before: before, after: after, data: after);
      });

  /// Deletes a loan with no repayments and returns it, so Undo can put it
  /// back with [undoDelete]. One with repayments is refused: its history
  /// is never deleted.
  Future<LoanResult<LoanLedger>> delete(String id) =>
      write('delete loan', () async {
        final before = await ledgerOf(id);
        if (before.hasRepayments) {
          throw LoanRefused(
            LoanErrorType.hasRepayments,
            L10n.current.loanCantDeleteRepaid,
          );
        }
        await repository.deleteLoan(id);
        await repository.deleteUnusedPeople();
        return (before: before, after: null, data: before);
      });

  /// Puts a deleted loan back as it was. A budget deleted meanwhile is
  /// dropped from it, as deleting the budget would have done.
  Future<LoanResult<LoanLedger>> undoDelete(LoanLedger deleted) =>
      write('undo delete loan', () async {
        final loan = deleted.loan;
        if (await repository.getLoan(loan.id) != null) {
          final stored = await ledgerOf(loan.id);
          return (before: null, after: null, data: stored);
        }
        final aside = await _existing(loan.setAsideBudgetId);
        await repository.createLoan((
          loan: loan.copyWith(
            setAsideBudgetId: aside,
            clearSetAside: aside == null,
          ),
          entries: [
            for (final e in deleted.entries)
              if (await _existing(e.budgetId) case final budgetId)
                e.copyWith(budgetId: budgetId, clearBudget: budgetId == null),
          ],
        ));
        final after = await ledgerOf(loan.id);
        return (before: null, after: after, data: after);
      });

  Future<String?> _existing(String? budgetId) async =>
      budgetId == null || await budgets.getBudgetById(budgetId) == null
      ? null
      : budgetId;

  Future<void> _checkDates(
    LoanDraft draft, {
    bool checkBudgetDates = true,
  }) async {
    checkNotInFuture(draft.date);
    final due = draft.dueDate;
    if (due != null && due.dateOnly.isBefore(draft.date.dateOnly)) {
      throw LoanRefused(
        LoanErrorType.invalidInput,
        L10n.current.loanDueBeforeStart,
      );
    }
    if (checkBudgetDates) {
      await checkBudget(
        draft.budgetId,
        currency: draft.currency,
        date: draft.date,
      );
    }
    final aside = draft.setAsideBudgetId;
    if (aside == null) return;
    final budget = await budgets.getBudgetById(aside);
    if (budget == null) {
      throw LoanRefused(
        LoanErrorType.budgetRefused,
        L10n.current.loanBudgetGone,
      );
    }
    if (!LoanSetAside.canKeep(
      budget,
      direction: draft.direction,
      currency: draft.currency,
      dueDate: due,
    )) {
      throw LoanRefused(
        LoanErrorType.budgetRefused,
        due == null || budget.currency != draft.currency
            ? L10n.current.loanBudgetCurrency(budget.name)
            : L10n.current.loanBudgetDates(
                AppDates.dayMonth(due),
                budget.name,
                AppDates.span(budget.startDate, budget.endDate),
              ),
      );
    }
  }

  /// The person [draft] names: someone already known by that name, else the
  /// loan's own person renamed when this is their only loan, else someone
  /// new. The contact typed goes with them.
  Future<LoanPerson> _personFor(
    LoanDraft draft, {
    required DateTime now,
    LoanPerson? current,
  }) async {
    final name = LoanWrite.checkedName(draft.personName);
    final contact = LoanWrite.cleaned(draft.contact);
    LoanPerson saved(LoanPerson p, String name) => LoanPerson(
      id: p.id,
      name: name,
      contact: contact,
      createdAt: p.createdAt,
      updatedAt: now,
    );
    if (current != null && current.isNamed(name)) return saved(current, name);
    final people = await repository.getPeople();
    for (final person in people) {
      if (person.isNamed(name)) return saved(person, person.name);
    }
    if (current != null) {
      final loans = await repository.getLoans();
      final theirs = loans.where((r) => r.loan.person.id == current.id);
      if (theirs.length == 1) return saved(current, name);
    }
    final taken = {for (final p in people) p.id};
    var id = 'person_${draft.id}';
    for (var n = 2; taken.contains(id); n++) {
      id = 'person_${draft.id}_$n';
    }
    return LoanPerson(
      id: id,
      name: name,
      contact: contact,
      createdAt: now,
      updatedAt: now,
    );
  }

  Never _refuseCancelled() => throw LoanRefused(
    LoanErrorType.invalidInput,
    L10n.current.loanIsCancelled,
  );
}
