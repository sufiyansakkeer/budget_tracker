import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../entities/loan.dart';
import '../entities/loan_entry.dart';
import 'loan_ledger.dart';

/// What loans do to one budget. Pure.
///
/// Money lent or paid back by the user leaves the budget; money borrowed or
/// paid back to the user reaches it; letting the rest go moves nothing. A
/// movement counts in the budget it names, when dated in its period. A
/// cancelled loan counts nowhere.
abstract final class LoanBudgetEffect {
  /// [entry]'s cash, signed for the budget it names.
  static int cashUnits(Loan loan, LoanEntry entry, MoneyMath money) {
    final units = money.toUnits(entry.amount);
    return switch (entry.kind) {
      LoanEntryKind.writtenOff => 0,
      LoanEntryKind.principal => loan.isLent ? -units : units,
      LoanEntryKind.repayment => loan.isLent ? units : -units,
    };
  }

  /// The signed total of a budget's loan movements in its period.
  static double cash(
    Iterable<LoanLedger> loans, {
    required String budgetId,
    required String currency,
    required DateTime start,
    required DateTime end,
  }) {
    final money = MoneyMath.forCurrency(currency);
    var units = 0;
    for (final l in loans) {
      if (l.loan.isCancelled || l.loan.currency != currency) continue;
      for (final e in l.entries) {
        if (e.budgetId != budgetId || !_within(e.date, start, end)) continue;
        units += cashUnits(l.loan, e, money);
      }
    }
    return money.toAmount(units);
  }

  /// Borrowed money [budgetId] keeps aside until it is paid back: still
  /// owed, due by [end]. Money already overdue stays aside while the budget
  /// runs, as an overdue bill does; an ended budget keeps nothing aside.
  static List<CommitmentOccurrence> setAside(
    Iterable<LoanLedger> loans, {
    required String budgetId,
    required String currency,
    required DateTime end,
    required DateTime today,
  }) {
    if (end.dateOnly.isBefore(today.dateOnly)) return const [];
    return [
      for (final l in loans)
        if (_isSetAside(l.loan, budgetId, currency, end) && l.outstanding > 0)
          CommitmentOccurrence.loan(
            loanId: l.loan.id,
            title: l.loan.person.name,
            amount: l.outstanding,
            dueDate: l.loan.dueDate!,
            isOverdue: l.loan.dueDate!.dateOnly.isBefore(today.dateOnly),
          ),
    ];
  }

  /// How far each day's movements changed what was free to spend: the cash,
  /// less what the movement set aside. Borrowing money that is set aside
  /// changes nothing on its day; paying it back from the same budget
  /// doesn't either.
  static Map<DateTime, double> byDay(
    Iterable<LoanLedger> loans, {
    required String budgetId,
    required String currency,
    required DateTime start,
    required DateTime end,
  }) {
    final money = MoneyMath.forCurrency(currency);
    final units = <DateTime, int>{};
    for (final l in loans) {
      if (l.loan.isCancelled || l.loan.currency != currency) continue;
      final aside = _isSetAside(l.loan, budgetId, currency, end);
      for (final e in l.entries) {
        if (!_within(e.date, start, end)) continue;
        var u = e.budgetId == budgetId ? cashUnits(l.loan, e, money) : 0;
        if (aside) {
          final amount = money.toUnits(e.amount);
          u += e.kind == LoanEntryKind.principal ? -amount : amount;
        }
        if (u == 0) continue;
        units.update(e.date.dateOnly, (v) => v + u, ifAbsent: () => u);
      }
    }
    return {
      for (final MapEntry(:key, :value) in units.entries)
        key: money.toAmount(value),
    };
  }

  /// [byDay] for [today] alone.
  static double onDay(
    Iterable<LoanLedger> loans, {
    required String budgetId,
    required String currency,
    required DateTime start,
    required DateTime end,
    required DateTime today,
  }) =>
      byDay(
        loans,
        budgetId: budgetId,
        currency: currency,
        start: start,
        end: end,
      )[today.dateOnly] ??
      0;

  /// [input] with its loans changed from [before] to [after]: a budget's
  /// figures as a form would leave them, without reading again.
  static SafeToSpendInput preview(
    SafeToSpendInput input, {
    required Iterable<LoanLedger> before,
    required Iterable<LoanLedger> after,
  }) {
    final money = MoneyMath.forCurrency(input.currency);
    double cashOf(Iterable<LoanLedger> loans) => cash(
      loans,
      budgetId: input.budgetId,
      currency: input.currency,
      start: input.startDate,
      end: input.endDate,
    );
    return input.copyWith(
      loanEffect: money.toAmount(
        money.toUnits(input.loanEffect) -
            money.toUnits(cashOf(before)) +
            money.toUnits(cashOf(after)),
      ),
      loansToday: onDay(
        after,
        budgetId: input.budgetId,
        currency: input.currency,
        start: input.startDate,
        end: input.endDate,
        today: input.today,
      ),
      loanCommitments: setAside(
        after,
        budgetId: input.budgetId,
        currency: input.currency,
        end: input.endDate,
        today: input.today,
      ),
    );
  }

  static bool _isSetAside(
    Loan loan,
    String budgetId,
    String currency,
    DateTime end,
  ) =>
      loan.setAsideBudgetId == budgetId &&
      !loan.isLent &&
      !loan.isCancelled &&
      loan.currency == currency &&
      loan.dueDate != null &&
      !loan.dueDate!.dateOnly.isAfter(end.dateOnly);

  static bool _within(DateTime date, DateTime start, DateTime end) =>
      !date.dateOnly.isBefore(start.dateOnly) &&
      !date.dateOnly.isAfter(end.dateOnly);
}
