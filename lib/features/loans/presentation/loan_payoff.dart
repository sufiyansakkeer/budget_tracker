import '../../../core/currency/currency_formatter.dart';
import '../../../core/currency/money_math.dart';
import '../../../core/dates/calendar_dates.dart';
import '../../../core/dates/date_range_format.dart';
import '../../../core/domain/entities/budget_entity.dart';
import '../../../l10n/l10n.dart';
import '../domain/services/loan_budgets.dart';
import '../domain/services/loan_ledger.dart';
import 'loan_copy.dart';

/// What the repayment that settled a loan did to a budget's daily amount,
/// said at the end of the loan's line ("₹136.36 more a day, to 31 Aug").
/// The figures are the engine's, before and after that repayment, so it is
/// only said while the loan and the budget are as that repayment left them:
/// an Undo, an edit of either or the next day ends it.
class LoanPayoff {
  final LoanLedger _loan;
  final LoanBudgetChange _change;
  final bool _active;

  const LoanPayoff._(this._loan, this._change, this._active);

  static LoanPayoff? _last;

  /// Whether [after] is a loan that [before] still held open.
  static bool settles(LoanBudgets? before, LoanLedger after) =>
      after.status == LoanStatus.settled &&
      (before?.loans.any((l) => l.loan.id == after.loan.id && l.isOpen) ??
          false);

  /// Keeps what settling did to today's amount, for the loan's page.
  static void remember(LoanBudgets? before, LoanLedger after) {
    _last = null;
    if (before == null || !settles(before, after)) return;
    final changes = before.changes(after);
    if (changes.isEmpty) return;
    final change = changes.firstWhere(
      (c) => c.budget.id == before.activeId,
      orElse: () => changes.first,
    );
    // Short of money the daily amount is no answer; the notice says that.
    if (change.after.shortfall > 0 || change.before.shortfall > 0) return;
    // On its last day there are no more days for it to be "a day" of.
    if (!change.budget.endDate.dateOnly.isAfter(before.today.dateOnly)) return;
    _last = LoanPayoff._(after, change, change.budget.id == before.activeId);
  }

  /// The line for [loan] while its budget is still what it was among
  /// [budgets], or null when there is nothing true to say.
  static String? of(LoanLedger loan, List<BudgetEntity> budgets) {
    final last = _last;
    if (last == null || last._loan != loan) return null;
    final then = _terms(last._change.budget);
    return budgets.any((b) => _terms(b) == then) ? last._words : null;
  }

  /// What the line's words and figure rest on. Not what is left in the
  /// budget: a purchase since doesn't change what the repayment did.
  static Object _terms(BudgetEntity b) => (
    b.id,
    b.name,
    b.currency,
    b.monthlyAmount,
    b.startDate,
    b.endDate,
    b.isArchived,
    b.reservedAmount,
    b.savingsTarget,
  );

  /// The two amounts as they are shown, one taken from the other.
  String? get _words {
    final budget = _change.budget;
    final money = MoneyMath.forCurrency(budget.currency);
    int shown(double v) => money.toUnits(
      CurrencyFormatter.floorForDisplay(v, code: budget.currency).amount,
    );
    final diff =
        shown(_change.after.dailySafeToSpend) -
        shown(_change.before.dailySafeToSpend);
    if (diff == 0) return null;
    final t = L10n.current;
    final amount = LoanCopy.money(money.toAmount(diff.abs()), budget.currency);
    final day = AppDates.dayMonth(budget.endDate);
    return switch ((diff > 0, _active)) {
      (true, true) => t.loanPayoffMore(amount, day),
      (false, true) => t.loanPayoffLess(amount, day),
      (true, false) => t.loanPayoffMoreIn(amount, budget.name, day),
      (false, false) => t.loanPayoffLessIn(amount, budget.name, day),
    };
  }
}
