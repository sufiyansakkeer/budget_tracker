import 'package:flutter/foundation.dart';

import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../dashboard/domain/services/bill_occurrence_enumerator.dart';
import '../../../dashboard/domain/services/unlinked_occurrences.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../loans/domain/services/loan_budget_effect.dart';
import '../../../loans/domain/services/loan_ledger.dart';
import '../../../loans/domain/services/loan_set_aside.dart';
import '../../domain/entities/safe_to_spend/currency_excluded_summary.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import '../../domain/services/budget_calculation_service.dart';
import '../../domain/services/safe_to_spend_calculator.dart';

/// What the budget form reads once to show what a draft budget gives: every
/// bill (null when they couldn't be read: the engine then reports bills as
/// unavailable), every budget, and the expenses of the budget being edited
/// (null for a new budget, or when they couldn't be read).
@immutable
class BudgetDraftSources {
  final List<BillEntity>? bills;
  final List<BudgetEntity> budgets;
  final List<ExpenseEntity>? expenses;

  /// Every loan, or null when they couldn't be read: an edit is then not
  /// worked out, and a new budget's set-asides are unknown.
  final List<LoanLedger>? loans;

  /// The budget a new one takes borrowed money over from.
  final BudgetEntity? after;

  const BudgetDraftSources({
    required this.bills,
    this.budgets = const [],
    this.expenses,
    this.loans = const [],
    this.after,
  });
}

/// The engine's result for a draft budget, and the bills in its dates that
/// no budget sets aside (disclosed, never deducted), each with what falls
/// due of it in the dates and its first due date there.
@immutable
class BudgetDraftResult {
  final SafeToSpendEntity e;
  final List<({BillEntity bill, double due, DateTime first})> notLinked;

  const BudgetDraftResult({required this.e, required this.notLinked});
}

/// Works out a budget that isn't saved yet with the same rules as every
/// other figure: [BillOccurrenceEnumerator] decides which bills it sets
/// aside, [SafeToSpendCalculator] works out Today's Safe Spending (as
/// `NextPeriodPlanner` does for a next period). This only gathers the
/// engine's inputs: the spending in the draft's dates is summed from the
/// expenses the form read, as `GetSafeToSpendUseCase` sums them in SQL.
/// Pure: nothing is read or written.
abstract final class BudgetDraftPreview {
  static const _enumerator = BillOccurrenceEnumerator();
  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());

  /// [draft] on [today]. For an edit, [draft] keeps the stored budget's id
  /// so the bills linked to it stay linked; [BudgetDraftSources.expenses]
  /// must then be known (null returns null: a figure without the spending
  /// would be optimistic). Null too when the engine can't evaluate it (an
  /// amount beyond what `MoneyMath` accepts).
  static BudgetDraftResult? of(
    BudgetEntity draft, {
    required BudgetDraftSources sources,
    required DateTime today,
    bool editing = false,
  }) {
    final loans = sources.loans;
    if (editing && (sources.expenses == null || loans == null)) return null;
    if (!MoneyMath.isWithinLimit(draft.monthlyAmount) ||
        draft.monthlyAmount <= 0) {
      return null;
    }
    final day = today.dateOnly;
    try {
      final budgetsById = {
        for (final b in sources.budgets) b.id: b,
        draft.id: draft,
      };
      final bills = sources.bills;
      final commitments = bills == null || loans == null
          ? null
          : _enumerator.forBudget(
              budget: draft,
              bills: bills,
              budgetsById: budgetsById,
              today: day,
            );
      final spent = _spending(draft, sources.expenses ?? const [], day);
      final e = _calculator.calculate(
        SafeToSpendInput(
          budgetId: draft.id,
          budgetName: draft.name,
          currency: draft.currency,
          startDate: draft.startDate,
          endDate: draft.endDate,
          today: day,
          budgetAmount: draft.monthlyAmount,
          periodSpent: spent.period,
          todaySpent: spent.today,
          committedSpentInPeriod: spent.committedPeriod,
          committedSpentToday: spent.committedToday,
          commitments: commitments?.occurrences,
          // A new budget holds no movements yet.
          loanEffect: editing && loans != null
              ? LoanBudgetEffect.cash(
                  loans,
                  budgetId: draft.id,
                  currency: draft.currency,
                  start: draft.startDate,
                  end: draft.endDate,
                )
              : 0,
          loansToday: editing && loans != null
              ? LoanBudgetEffect.onDay(
                  loans,
                  budgetId: draft.id,
                  currency: draft.currency,
                  start: draft.startDate,
                  end: draft.endDate,
                  today: day,
                )
              : 0,
          loanCommitments: LoanBudgetEffect.setAside(
            [
              for (final l in loans ?? const <LoanLedger>[])
                if (editing)
                  l
                else if (LoanSetAside.takenOverBy(
                  draft,
                  after: sources.after,
                  today: day,
                  loans: [l],
                  budgets: sources.budgets,
                ).isNotEmpty)
                  LoanLedger.build(
                    loan: l.loan.copyWith(setAsideBudgetId: draft.id),
                    entries: l.entries,
                    today: day,
                  ),
            ],
            budgetId: draft.id,
            currency: draft.currency,
            end: draft.endDate,
            today: day,
          ),
          currencyExcluded:
              commitments?.currencyExcluded ?? CurrencyExcludedSummary.none,
          unlinked: commitments?.unlinked ?? UnlinkedCommitmentSummary.none,
          reservedAmount: draft.reservedAmount,
          savingsTarget: draft.savingsTarget,
        ),
      );
      return BudgetDraftResult(
        e: e,
        notLinked: bills == null
            ? const []
            : _notLinked(draft, bills, budgetsById, day),
      );
    } catch (error) {
      debugPrint('[error] Working out a draft budget: $error');
      return null;
    }
  }

  /// The draft's spending as the statistics read it: everything in its
  /// dates, today's when it runs today, and the bill payments among them.
  static ({
    double period,
    double today,
    double committedPeriod,
    double committedToday,
  })
  _spending(BudgetEntity draft, List<ExpenseEntity> expenses, DateTime day) {
    final money = MoneyMath.forCurrency(draft.currency);
    final start = draft.startDate.dateOnly;
    final end = draft.endDate.dateOnly;
    final runs = draft.isActiveOn(day);
    var period = 0, today = 0, committedPeriod = 0, committedToday = 0;
    for (final x in expenses) {
      final d = x.date.dateOnly;
      if (d.isBefore(start) || d.isAfter(end)) continue;
      final u = money.toUnits(x.amount);
      final isToday = runs && d == day;
      period += u;
      if (isToday) today += u;
      if (x.billId != null) {
        committedPeriod += u;
        if (isToday) committedToday += u;
      }
    }
    return (
      period: money.toAmount(period),
      today: money.toAmount(today),
      committedPeriod: money.toAmount(committedPeriod),
      committedToday: money.toAmount(committedToday),
    );
  }

  /// Each bill no budget sets aside in the draft's dates (from today, or
  /// the start if later), summed over its occurrences there.
  static List<({BillEntity bill, double due, DateTime first})> _notLinked(
    BudgetEntity draft,
    List<BillEntity> bills,
    Map<String, BudgetEntity> budgetsById,
    DateTime day,
  ) {
    final money = MoneyMath.forCurrency(draft.currency);
    final byBill = <String, ({BillEntity bill, int units, DateTime first})>{};
    for (final (due, bill) in unlinkedOccurrences(
      enumerator: _enumerator,
      budget: draft,
      bills: bills,
      budgetsById: budgetsById,
      today: day,
    )) {
      final had = byBill[bill.id];
      byBill[bill.id] = (
        bill: bill,
        units: (had?.units ?? 0) + money.toUnits(bill.amount),
        first: had == null || due.isBefore(had.first) ? due : had.first,
      );
    }
    final list = [
      for (final v in byBill.values)
        (bill: v.bill, due: money.toAmount(v.units), first: v.first),
    ]..sort((a, b) => a.first.compareTo(b.first));
    return list;
  }
}
