import '../../../../core/currency/money_math.dart';
import '../entities/loan_entry.dart';
import 'loan_budgets.dart';
import 'loan_ledger.dart';

/// A repayment being entered, or changed, before it is saved: what was
/// owed, what this leaves, and the loan as it would be. Pure.
class RepaymentDraft {
  /// The loan as stored.
  final LoanLedger ledger;

  /// The repayment being changed; null for a new one.
  final LoanEntry? editing;
  final double amount;

  /// Whatever [amount] leaves is let go with it.
  final bool letRestGo;
  final DateTime date;
  final String? budgetId;

  const RepaymentDraft({
    required this.ledger,
    this.editing,
    required this.amount,
    this.letRestGo = false,
    required this.date,
    this.budgetId,
  });

  MoneyMath get _money => MoneyMath.forCurrency(ledger.loan.currency);

  /// What was owed before this repayment.
  double get owed => _money.toAmount(
    _money.toUnits(ledger.outstanding) + _money.toUnits(editing?.amount ?? 0),
  );

  /// What [amount] leaves, before any of it is let go; below zero when it
  /// is too much.
  double get rest =>
      _money.toAmount(_money.toUnits(owed) - _money.toUnits(amount));

  double get letGo => letRestGo && rest > 0 ? rest : 0;

  /// Still owed afterwards; never below zero.
  double get left => rest <= 0 || letRestGo ? 0 : rest;

  /// How much [amount] is over what is owed, or 0.
  double get over => rest < 0 ? -rest : 0;

  /// What was repaid when [left] is what's still owed.
  double repaidFor(double left) {
    final units = _money.toUnits(owed) - _money.toUnits(left);
    return _money.toAmount(units < 0 ? 0 : units);
  }

  /// The loan with this repayment in it, to show what it does to a budget.
  LoanLedger get after => ledger.copyWith(
    entries: [
      for (final e in ledger.entries)
        if (e.id != editing?.id) e,
      if (amount > 0 && over == 0)
        LoanEntry(
          id: editing?.id ?? 'draft',
          loanId: ledger.loan.id,
          kind: LoanEntryKind.repayment,
          amount: amount,
          date: date,
          budgetId: budgetId,
          createdAt: editing?.createdAt ?? date,
          updatedAt: date,
        ),
      if (letGo > 0)
        LoanEntry(
          id: 'draft_rest',
          loanId: ledger.loan.id,
          kind: LoanEntryKind.writtenOff,
          amount: letGo,
          date: date,
          createdAt: date,
          updatedAt: date,
        ),
    ],
  );

  /// The budget a new repayment starts on: the one keeping money aside for
  /// it, else the last repayment's, else the loan's. Null when that was no
  /// budget. One that can't take it any more gives way to one that can.
  static String? budgetFor(
    LoanLedger ledger,
    LoanBudgets budgets, {
    required DateTime date,
  }) => refit(wantedBudget(ledger), ledger, budgets, date: date);

  /// [budgetFor] before asking whether that budget can take it.
  static String? wantedBudget(LoanLedger ledger) =>
      ledger.loan.setAsideBudgetId ??
      ledger.entries
          .lastWhere((e) => e.kind != LoanEntryKind.writtenOff)
          .budgetId;

  /// [wanted] when it can take a repayment on [date], preferring one that
  /// runs today.
  static String? refit(
    String? wanted,
    LoanLedger ledger,
    LoanBudgets budgets, {
    required DateTime date,
  }) => wanted == null
      ? null
      : budgets.fitting(wanted, currency: ledger.loan.currency, date: date);
}
