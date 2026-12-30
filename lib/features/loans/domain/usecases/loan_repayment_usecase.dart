import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';
import '../entities/loan_entry.dart';
import '../entities/loan_failure.dart';
import '../services/loan_ledger.dart';
import 'loan_write.dart';

/// Records, edits and removes repayments, and lets the rest of a loan go.
///
/// What is still owed is read inside the write's transaction, so two
/// repayments can't both pass the "not more than owed" check. A repayment
/// is never an expense and never income.
///
/// Callers notify the loan and budget buses after a successful write; this
/// use case notifies nothing.
class LoanRepaymentUseCase extends LoanWrite {
  LoanRepaymentUseCase({
    required super.repository,
    required super.budgets,
    super.clock,
  });

  /// [entryId] is made once by the sheet when it opens: recording the same
  /// id twice changes nothing. With [letRestGo], whatever this repayment
  /// leaves is let go with it.
  Future<LoanResult<LoanLedger>> record({
    required String entryId,
    required String loanId,
    required double amount,
    required DateTime date,
    String? budgetId,
    String? note,
    bool letRestGo = false,
  }) => write('record repayment', () async {
    final before = await _openLoan(loanId);
    if (before.entries.any((e) => e.id == entryId)) return _same(before);
    if (before.outstanding <= 0) _refuseNothingOwed();
    final money = MoneyMath.forCurrency(before.loan.currency);
    final paid = checkedAmount(amount, before.loan.currency);
    final leftU = money.toUnits(before.outstanding) - money.toUnits(paid);
    if (leftU < 0) _refuseTooMuch(before.outstanding, before.loan.currency);
    await _checkDate(before, date);
    await checkBudget(budgetId, currency: before.loan.currency, date: date);
    final now = clock();
    await repository.createEntry(
      LoanEntry(
        id: entryId,
        loanId: loanId,
        kind: LoanEntryKind.repayment,
        amount: paid,
        date: date.dateOnly,
        budgetId: budgetId,
        note: LoanWrite.cleaned(note),
        createdAt: now,
        updatedAt: now,
      ),
    );
    if (letRestGo && leftU > 0) {
      await repository.createEntry(
        LoanEntry(
          id: '${entryId}_rest',
          loanId: loanId,
          kind: LoanEntryKind.writtenOff,
          amount: money.toAmount(leftU),
          date: date.dateOnly,
          createdAt: now,
          // After the repayment it follows, on the same day.
          updatedAt: now,
        ),
      );
    }
    return _changed(before);
  });

  /// Lets go of everything still owed: no money moves, and the loan is
  /// settled.
  Future<LoanResult<LoanLedger>> letGo({
    required String entryId,
    required String loanId,
    String? note,
  }) => write('let the rest go', () async {
    final before = await _openLoan(loanId);
    if (before.entries.any((e) => e.id == entryId)) return _same(before);
    if (before.outstanding <= 0) _refuseNothingOwed();
    final now = clock();
    await repository.createEntry(
      LoanEntry(
        id: entryId,
        loanId: loanId,
        kind: LoanEntryKind.writtenOff,
        amount: before.outstanding,
        date: now.dateOnly,
        note: LoanWrite.cleaned(note),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return _changed(before);
  });

  /// Saves another amount, date, budget or note for a repayment.
  Future<LoanResult<LoanLedger>> update({
    required String entryId,
    required double amount,
    required DateTime date,
    String? budgetId,
    String? note,
  }) => write('update repayment', () async {
    final entry = await _repayment(entryId);
    final before = await _openLoan(entry.loanId);
    final currency = before.loan.currency;
    final money = MoneyMath.forCurrency(currency);
    final paid = checkedAmount(amount, currency);
    final limitU =
        money.toUnits(before.outstanding) + money.toUnits(entry.amount);
    if (money.toUnits(paid) > limitU) {
      _refuseTooMuch(money.toAmount(limitU), currency);
    }
    await _checkDate(before, date);
    if (budgetId != entry.budgetId || date.dateOnly != entry.date.dateOnly) {
      await checkBudget(budgetId, currency: currency, date: date);
    }
    final text = LoanWrite.cleaned(note);
    await repository.updateEntry(
      entry.copyWith(
        amount: paid,
        date: date.dateOnly,
        budgetId: budgetId,
        clearBudget: budgetId == null,
        note: text,
        clearNote: text == null,
        updatedAt: clock(),
      ),
    );
    return _changed(before);
  });

  /// Takes repayments or a let-go back out, so that money is owed again.
  /// The original amount can't be removed this way.
  Future<LoanResult<LoanLedger>> remove(List<String> entryIds) =>
      write('remove repayment', () async {
        final entries = [for (final id in entryIds) await _repayment(id)];
        final before = await _openLoan(entries.first.loanId);
        for (final entry in entries) {
          await repository.deleteEntry(entry.id);
        }
        return _changed(before);
      });

  /// Puts removed [entries] back (Undo). Refused when something recorded
  /// since then leaves no room for them.
  Future<LoanResult<LoanLedger>> putBack(List<LoanEntry> entries) =>
      write('undo remove repayment', () async {
        final before = await _openLoan(entries.first.loanId);
        final money = MoneyMath.forCurrency(before.loan.currency);
        final missing = [
          for (final e in entries)
            if (!before.entries.any((s) => s.id == e.id)) e,
        ];
        if (money.sumUnits(missing.map((e) => e.amount)) >
            money.toUnits(before.outstanding)) {
          _refuseTooMuch(before.outstanding, before.loan.currency);
        }
        for (final e in missing) {
          final id = e.budgetId;
          final gone = id != null && await budgets.getBudgetById(id) == null;
          await repository.createEntry(e.copyWith(clearBudget: gone));
        }
        return _changed(before);
      });

  Future<({LoanLedger? before, LoanLedger? after, LoanLedger data})> _changed(
    LoanLedger before,
  ) async {
    final after = await ledgerOf(before.loan.id);
    return (before: before, after: after, data: after);
  }

  ({LoanLedger? before, LoanLedger? after, LoanLedger data}) _same(
    LoanLedger stored,
  ) => (before: null, after: null, data: stored);

  Future<LoanLedger> _openLoan(String id) async {
    final ledger = await ledgerOf(id);
    if (ledger.loan.isCancelled) {
      throw LoanRefused(
        LoanErrorType.invalidInput,
        L10n.current.loanIsCancelled,
      );
    }
    return ledger;
  }

  Future<LoanEntry> _repayment(String id) async {
    final entry = await repository.getEntry(id);
    if (entry == null || entry.kind == LoanEntryKind.principal) {
      throw LoanRefused(LoanErrorType.notFound, L10n.current.loanNotFound);
    }
    return entry;
  }

  Future<void> _checkDate(LoanLedger loan, DateTime date) async {
    checkNotInFuture(date);
    final start = loan.principal.date;
    if (date.dateOnly.isBefore(start.dateOnly)) {
      throw LoanRefused(
        LoanErrorType.invalidInput,
        L10n.current.loanRepaymentBeforeStart(AppDates.dayMonth(start)),
      );
    }
  }

  Never _refuseNothingOwed() =>
      throw LoanRefused(LoanErrorType.tooMuch, L10n.current.loanNothingOwed);

  Never _refuseTooMuch(double limit, String currency) => throw LoanRefused(
    LoanErrorType.tooMuch,
    L10n.current.loanTooMuch(LoanWrite.money(limit, currency)),
  );
}
