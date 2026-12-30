import 'package:equatable/equatable.dart';

import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../../bills/domain/entities/bill_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../budget/domain/services/budget_names.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../../loans/domain/services/loan_ledger.dart';
import '../../../loans/domain/services/loan_set_aside.dart';
import 'bill_occurrence_enumerator.dart';

/// The period after one that ended, ready to start in one tap: the budget
/// to create, the bills it sets aside, and its first day's figure.
class NextPeriodPlan extends Equatable {
  /// The ended budget's amount, currency, set-asides and look over the next
  /// dates, named by [BudgetNames.next]. Its id ([draftId]) is a stand-in
  /// until it is started.
  final BudgetEntity budget;

  /// The bills it sets aside once started, by id, each with the budget it is
  /// linked to now (null: none), so starting can be undone. In its currency,
  /// due in its period, set aside by no budget: the ended budget's bills
  /// and any linked to none. A bill whose current occurrence the budget it
  /// is linked to still sets aside today is left where it is.
  final Map<String, String?> links;

  /// The engine's result for its first day (today, when the period has
  /// already begun) with [links] set aside and nothing spent.
  final SafeToSpendEntity firstDay;

  const NextPeriodPlan({
    required this.budget,
    required this.links,
    required this.firstDay,
  });

  /// The stand-in id [budget] carries until it is created.
  static const String draftId = 'next-period';

  @override
  List<Object?> get props => [budget, links, firstDay];
}

/// Works out a [NextPeriodPlan] with the same rules as everything else:
/// [BillOccurrenceEnumerator] decides which bills it would set aside and
/// [SafeToSpendCalculator] works out the figure. Pure: nothing is read or
/// written.
class NextPeriodPlanner {
  final BillOccurrenceEnumerator enumerator;
  final SafeToSpendCalculator calculator;

  const NextPeriodPlanner({required this.enumerator, required this.calculator});

  /// The period after [ended], from [start] to [end], seen on [today].
  /// [bills] and [budgets] are every bill and budget (archived included);
  /// [loans] every loan, for the borrowed money it would keep aside, taken
  /// over from [loansFrom] (default: [ended]).
  NextPeriodPlan plan({
    required BudgetEntity ended,
    required DateTime start,
    required DateTime end,
    required List<BillEntity> bills,
    required List<BudgetEntity> budgets,
    required DateTime today,
    List<LoanLedger> loans = const [],
    BudgetEntity? loansFrom,
  }) {
    final draft = ended.copyWith(
      id: NextPeriodPlan.draftId,
      name: BudgetNames.next(ended, start, end),
      startDate: start.dateOnly,
      endDate: end.dateOnly,
      isArchived: false,
      remainingAmount: ended.monthlyAmount,
    );
    // Its first day: the start, or today once the period has begun.
    final day = start.dateOnly.isAfter(today.dateOnly)
        ? start.dateOnly
        : today.dateOnly;
    final budgetsById = {for (final b in budgets) b.id: b, draft.id: draft};

    final links = {
      for (final bill in enumerator.billsNotSetAside(
        budget: draft,
        bills: bills,
        budgetsById: budgetsById,
        today: day,
      ))
        // A bill whose current occurrence is still set aside where it is
        // linked today (December's 15 Dec, unpaid, while December runs)
        // stays there: linking it now would stop that budget deducting it.
        if (bill.currency == draft.currency &&
            !BillOccurrenceEnumerator.setsAsideCurrentOccurrence(
              bill,
              budgetsById[bill.budgetId],
              today,
            ))
          bill.id: bill.budgetId,
    };
    final linked = [
      for (final bill in bills)
        links.containsKey(bill.id) ? bill.copyWith(budgetId: draft.id) : bill,
    ];
    final commitments = enumerator.forBudget(
      budget: draft,
      bills: linked,
      budgetsById: budgetsById,
      today: day,
    );
    final firstDay = calculator.calculate(
      SafeToSpendInput(
        budgetId: draft.id,
        budgetName: draft.name,
        currency: draft.currency,
        startDate: draft.startDate,
        endDate: draft.endDate,
        today: day,
        budgetAmount: draft.monthlyAmount,
        // A new budget holds no expenses yet.
        periodSpent: 0,
        todaySpent: 0,
        commitments: commitments.occurrences,
        loanCommitments: [
          for (final l in LoanSetAside.takenOverBy(
            draft,
            after: loansFrom ?? ended,
            today: today,
            loans: loans,
            budgets: budgets,
          ))
            CommitmentOccurrence.loan(
              loanId: l.loan.id,
              title: l.loan.person.name,
              amount: l.outstanding,
              dueDate: l.loan.dueDate!,
              isOverdue: l.loan.dueDate!.dateOnly.isBefore(day),
            ),
        ],
        currencyExcluded: commitments.currencyExcluded,
        unlinked: commitments.unlinked,
        reservedAmount: draft.reservedAmount,
        savingsTarget: draft.savingsTarget,
      ),
    );
    return NextPeriodPlan(budget: draft, links: links, firstDay: firstDay);
  }
}
